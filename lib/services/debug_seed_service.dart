import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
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

      final lat = centerLat + latOffset;
      final lng = centerLng + lngOffset;

      final timestamp = now.subtract(
        Duration(minutes: _random.nextInt(20)),
      );

      final expiresAt = now.add(
        Duration(minutes: 40 + _random.nextInt(40)),
      );

      final condition = conditions[_random.nextInt(conditions.length)];
      final name = dummyNames[i % dummyNames.length];

      final docRef = _firestore.collection('reports').doc('dummy_seed_$i');

      final report = Report(
        id: docRef.id,
        uid: 'dummy_user_$i',
        displayName: name,
        condition: condition,
        geoPoint: GeoPoint(lat, lng),
        geohash: '',
        areaName: 'Sekitar ${name.substring(0, 1)}',
        timestamp: timestamp,
        expiresAt: expiresAt,
      );

      batch.set(docRef, report.toFirestore());
    }

    await batch.commit();
  }

  Future<void> clearSeedReports() async {
    final snapshot = await _firestore.collection('reports').get();

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      if (doc.id.startsWith('dummy_seed_')) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();
  }
}