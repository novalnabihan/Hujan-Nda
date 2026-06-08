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
      final areaName = 'Sekitar ${name.substring(0, 1)}';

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
        areaName: areaName,
        timestamp: timestamp,
        expiresAt: expiresAt,
        isConsistent: null,
      );

      final reportData = report.toFirestore()
        ..addAll({
          'is_debug_seed': true,
        });

      batch.set(reportRef, reportData);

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
          'dominant_area': areaName,
          'last_report_at': Timestamp.fromDate(timestamp),
          'created_at': FieldValue.serverTimestamp(),
          'is_debug_seed': true,
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<void> clearSeedReports() async {
    final reportsSnapshot = await _firestore
        .collection('reports')
        .where('is_debug_seed', isEqualTo: true)
        .get();

    final usersSnapshot = await _firestore
        .collection('users')
        .where('is_debug_seed', isEqualTo: true)
        .get();

    final allDocs = [
      ...reportsSnapshot.docs,
      ...usersSnapshot.docs,
    ];

    if (allDocs.isEmpty) return;

    WriteBatch batch = _firestore.batch();
    int operationCount = 0;

    for (final doc in allDocs) {
      batch.delete(doc.reference);
      operationCount++;

      if (operationCount == 450) {
        await batch.commit();
        batch = _firestore.batch();
        operationCount = 0;
      }
    }

    if (operationCount > 0) {
      await batch.commit();
    }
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