import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';

import '../models/report.dart';

class DebugSeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Random _random = Random();

  Future<void> seedWeatherReports({
    required double centerLat,
    required double centerLng,
    int count = 12,
  }) async {
    final batch = _firestore.batch();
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
      'Indra',
      'Jihan',
      'Kevin',
      'Lina',
    ];

    final conditions = WeatherCondition.all;

    for (int i = 0; i < count; i++) {
      final latOffset = (_random.nextDouble() - 0.5) * 0.02;
      final lngOffset = (_random.nextDouble() - 0.5) * 0.02;

      final lat = _roundCoordinate(centerLat + latOffset);
      final lng = _roundCoordinate(centerLng + lngOffset);

      final geoPoint = GeoPoint(lat, lng);
      final geoFirePoint = GeoFirePoint(geoPoint);

      final timestamp = now.subtract(
        Duration(minutes: _random.nextInt(20)),
      );

      final expiresAt = timestamp.add(const Duration(minutes: 60));

      final condition = conditions[_random.nextInt(conditions.length)];
      final name = dummyNames[i % dummyNames.length];
      final dummyUid = 'dummy_user_$i';
      final initials = _getInitials(name);

      final reportRef = _firestore.collection('reports').doc();
      final userRef = _firestore.collection('users').doc(dummyUid);

      final report = Report(
        id: reportRef.id,
        uid: dummyUid,
        displayName: name,
        userInitials: initials,
        condition: condition,
        geoPoint: geoPoint,
        geohash: geoFirePoint.geohash,
        areaName: 'Sekitar ${name.substring(0, 1)}',
        timestamp: timestamp,
        expiresAt: expiresAt,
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
          'dominant_area': 'Sekitar ${name.substring(0, 1)}',
          'last_report_at': Timestamp.fromDate(timestamp),
          'created_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<void> clearSeedReports() async {
    final snapshot = await _firestore.collection('reports').get();
    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final userId = data['user_id']?.toString() ?? data['uid']?.toString() ?? '';

      if (userId.startsWith('dummy_user_')) {
        batch.delete(doc.reference);
      }
    }

    final usersSnapshot = await _firestore.collection('users').get();

    for (final doc in usersSnapshot.docs) {
      if (doc.id.startsWith('dummy_user_')) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();
  }

  double _roundCoordinate(double value) {
    return double.parse(value.toStringAsFixed(3));
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();

    if (parts.isEmpty) return 'AN';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}