import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:geolocator/geolocator.dart';

import '../models/report.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> submitReport(String condition) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User tidak login');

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
    final userRef = _firestore.collection('users').doc(user.uid);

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

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        transaction.set(userRef, {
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

      transaction.set(reportRef, report.toFirestore());

      transaction.set(
        userRef,
        {
          'user_id': user.uid,
          'display_name': displayName,
          'initials': initials,
          'radius_km': 5,
          'total_reports': FieldValue.increment(1),
          'dominant_area': areaName,
          'last_report_at': FieldValue.serverTimestamp(),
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

      final report = Report(
        id: reportRef.id,
        uid: dummyUid,
        displayName: name,
        userInitials: initials,
        condition: conditions[random.nextInt(conditions.length)],
        geoPoint: geoPoint,
        geohash: geoFirePoint.geohash,
        areaName: 'Sekitar Kamu',
        timestamp: now.subtract(Duration(minutes: random.nextInt(30))),
        expiresAt: now.add(const Duration(minutes: 60)),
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