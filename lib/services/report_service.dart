import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:geolocator/geolocator.dart';

import '../models/report.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Duration get _rateLimitDuration =>
      kDebugMode ? const Duration(seconds: 30) : const Duration(minutes: 30);

  Future<void> submitReport(String condition) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User tidak login');

    final userRef = _firestore.collection('users').doc(user.uid);

    await _checkRateLimit(userRef);

    final position = await _getCurrentLocation();
    final roundedLat = _roundCoordinate(position.latitude);
    final roundedLng = _roundCoordinate(position.longitude);

    final areaName = await _getAreaName(roundedLat, roundedLng);
    final geoPoint = GeoPoint(roundedLat, roundedLng);
    final geoFirePoint = GeoFirePoint(geoPoint);

    final now = DateTime.now();
    final initials = _getInitials(user.displayName);
    final displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : 'Anonim';

    final reportRef = _firestore.collection('reports').doc();

    final report = Report(
      id: reportRef.id,
      uid: user.uid,
      displayName: displayName,
      userInitials: initials,
      condition: condition,
      geoPoint: geoPoint,
      geohash: geoFirePoint.geohash,
      areaName: areaName,
      timestamp: now,
      expiresAt: now.add(const Duration(minutes: 60)),
      isConsistent: null,
    );

    final activeReportsSnapshot = await _firestore
        .collection('reports')
        .where('user_id', isEqualTo: user.uid)
        .where('expires_at', isGreaterThan: Timestamp.fromDate(now))
        .get();

    final batch = _firestore.batch();

    for (final doc in activeReportsSnapshot.docs) {
      batch.update(doc.reference, {
        'expires_at': Timestamp.fromDate(now),
      });
    }

    final userSnapshot = await userRef.get();

    if (!userSnapshot.exists) {
      batch.set(userRef, {
        'user_id': user.uid,
        'display_name': displayName,
        'initials': initials,
        'radius_km': 5,
        'total_reports': 0,
        'consistent_reports': 0,
        'total_reports_with_comparison': 0,
        'consistency_rate': 0.0,
        'dominant_area': '',
        'last_report_at': null,
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    batch.set(reportRef, report.toFirestore());

    batch.set(
      userRef,
      {
        'user_id': user.uid,
        'display_name': displayName,
        'initials': initials,
        'total_reports': FieldValue.increment(1),
        'dominant_area': areaName,
        'last_report_at': Timestamp.fromDate(now),
      },
      SetOptions(merge: true),
    );

    await batch.commit();

    await _evaluateConsistencyAndUpdateUserStats(
      report: report,
      reportRef: reportRef,
      userRef: userRef,
    );
  }

  Future<void> _checkRateLimit(
    DocumentReference<Map<String, dynamic>> userRef,
  ) async {
    final snapshot = await userRef.get();

    if (!snapshot.exists) return;

    final data = snapshot.data() ?? {};
    final lastReportAtRaw = data['last_report_at'];

    if (lastReportAtRaw is! Timestamp) return;

    final lastReportAt = lastReportAtRaw.toDate();
    final now = DateTime.now();
    final nextAllowedAt = lastReportAt.add(_rateLimitDuration);

    if (now.isBefore(nextAllowedAt)) {
      final remaining = nextAllowedAt.difference(now);
      final remainingMinutes = remaining.inMinutes;
      final remainingSeconds = remaining.inSeconds % 60;

      if (kDebugMode) {
        final secondsText = remaining.inSeconds <= 1
            ? '1 detik'
            : '${remaining.inSeconds} detik';
        throw Exception(
          'Kamu baru saja lapor. Coba lagi dalam $secondsText.',
        );
      }

      final minutesText = remainingMinutes <= 1
          ? '1 menit'
          : '$remainingMinutes menit';

      final secondsSuffix =
          remainingMinutes == 0 && remainingSeconds > 0
              ? ' ${remainingSeconds} detik'
              : '';

      throw Exception(
        'Kamu baru saja lapor. Coba lagi dalam $minutesText$secondsSuffix.',
      );
    }
  }

  Future<void> _evaluateConsistencyAndUpdateUserStats({
    required Report report,
    required DocumentReference<Map<String, dynamic>> reportRef,
    required DocumentReference<Map<String, dynamic>> userRef,
  }) async {
    final center = GeoFirePoint(report.geoPoint);

    final nearbyDocs =
        await GeoCollectionReference<Map<String, dynamic>>(
      _firestore.collection('reports'),
    ).fetchWithin(
      center: center,
      radiusInKm: 2,
      field: 'geo',
      geopointFrom: (data) {
        final geo = data['geo'];
        if (geo is Map<String, dynamic> && geo['geopoint'] is GeoPoint) {
          return geo['geopoint'] as GeoPoint;
        }
        return const GeoPoint(0, 0);
      },
    );

    final windowStart = report.timestamp.subtract(const Duration(minutes: 30));

    final comparableReports = nearbyDocs
        .where((doc) => doc.id != reportRef.id)
        .map((doc) => Report.fromFirestore(doc))
        .where((other) {
          final inTimeWindow =
              other.timestamp.isAfter(windowStart) ||
              other.timestamp.isAtSameMomentAs(windowStart);
          final notExpired = other.expiresAt.isAfter(report.timestamp);
          final differentUser = other.uid != report.uid;
          return inTimeWindow && notExpired && differentUser;
        })
        .toList();

    if (comparableReports.isEmpty) {
      return;
    }

    final Map<String, int> counts = {};
    for (final other in comparableReports) {
      counts[other.condition] = (counts[other.condition] ?? 0) + 1;
    }

    if (counts.isEmpty) return;

    final sortedCounts = counts.values.toList()..sort((a, b) => b.compareTo(a));
    if (sortedCounts.length > 1 && sortedCounts[0] == sortedCounts[1]) {
      return;
    }

    String? majorityCondition;
    int highestCount = 0;

    counts.forEach((condition, count) {
      if (count > highestCount) {
        highestCount = count;
        majorityCondition = condition;
      }
    });

    if (majorityCondition == null) return;

    final isConsistent = report.condition == majorityCondition;

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final userData = userSnapshot.data() ?? {};

      final currentConsistentReports =
          (userData['consistent_reports'] as num?)?.toInt() ?? 0;
      final currentReportsWithComparison =
          (userData['total_reports_with_comparison'] as num?)?.toInt() ?? 0;

      final nextConsistentReports =
          currentConsistentReports + (isConsistent ? 1 : 0);
      final nextReportsWithComparison = currentReportsWithComparison + 1;
      final nextConsistencyRate = nextReportsWithComparison == 0
          ? 0.0
          : nextConsistentReports / nextReportsWithComparison;

      transaction.update(reportRef, {
        'is_consistent': isConsistent,
      });

      transaction.set(
        userRef,
        {
          'consistent_reports': nextConsistentReports,
          'total_reports_with_comparison': nextReportsWithComparison,
          'consistency_rate': nextConsistencyRate,
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> seedDummyReports() async {
    final batch = _firestore.batch();
    final random = Random();

    final basePosition = await _getCurrentLocation();
    final now = DateTime.now();

    final dummyNames = [
      'Andi',
      'Budi',
      'Citra',
      'Dewi',
      'Eka',
      'Fajar',
      'Gina',
      'Hana',
    ];

    final conditions = WeatherCondition.all;

    for (int i = 0; i < 8; i++) {
      final latOffset = (random.nextDouble() - 0.5) * 0.04;
      final lngOffset = (random.nextDouble() - 0.5) * 0.04;

      final lat = _roundCoordinate(basePosition.latitude + latOffset);
      final lng = _roundCoordinate(basePosition.longitude + lngOffset);

      final geoPoint = GeoPoint(lat, lng);
      final geoFirePoint = GeoFirePoint(geoPoint);

      final dummyUid = 'dummy_user_$i';
      final name = dummyNames[i % dummyNames.length];
      final initials = _getInitials(name);

      final reportRef = _firestore.collection('reports').doc();
      final userRef = _firestore.collection('users').doc(dummyUid);

      final reportTimestamp = now.subtract(
        Duration(minutes: random.nextInt(30)),
      );

      final report = Report(
        id: reportRef.id,
        uid: dummyUid,
        displayName: name,
        userInitials: initials,
        condition: conditions[random.nextInt(conditions.length)],
        geoPoint: geoPoint,
        geohash: geoFirePoint.geohash,
        areaName: 'Sekitar Kamu',
        timestamp: reportTimestamp,
        expiresAt: reportTimestamp.add(const Duration(minutes: 60)),
        isConsistent: null,
      );

      batch.set(reportRef, report.toFirestore());

      batch.set(
        userRef,
        {
          'user_id': dummyUid,
          'display_name': name,
          'initials': initials,
          'radius_km': 5,
          'total_reports': FieldValue.increment(1),
          'consistent_reports': 0,
          'total_reports_with_comparison': 0,
          'consistency_rate': 0.0,
          'dominant_area': 'Sekitar Kamu',
          'last_report_at': FieldValue.serverTimestamp(),
          'created_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('GPS tidak aktif. Aktifkan lokasi terlebih dahulu.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin lokasi ditolak.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Buka settings untuk mengaktifkan.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<String> _getAreaName(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return 'Lokasi tidak diketahui';

      final place = placemarks.first;

      if (place.subLocality?.trim().isNotEmpty == true) {
        return place.subLocality!.trim();
      }

      if (place.locality?.trim().isNotEmpty == true) {
        return place.locality!.trim();
      }

      return 'Lokasi tidak diketahui';
    } catch (_) {
      return 'Lokasi tidak diketahui';
    }
  }

  double _roundCoordinate(double value) {
    return double.parse(value.toStringAsFixed(3));
  }

  String _getInitials(String? displayName) {
    final name = (displayName ?? '').trim();
    if (name.isEmpty) return 'AN';

    final parts = name.split(' ').where((e) => e.isNotEmpty).toList();
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}