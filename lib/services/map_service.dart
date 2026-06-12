import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../models/report.dart';

class MapService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Distance _distance = const Distance();

  Stream<List<Report>> getNearbyReports({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
  }) {
    final center = LatLng(lat, lng);

    return _firestore
        .collection('reports')
        .where('expires_at', isGreaterThan: Timestamp.now())
        .orderBy('expires_at')
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => Report.fromFirestore(doc))
              .where((report) {
                final hasValidPoint =
                    report.geoPoint.latitude != 0 || report.geoPoint.longitude != 0;
                if (!hasValidPoint) return false;

                final reportPoint = LatLng(
                  report.geoPoint.latitude,
                  report.geoPoint.longitude,
                );

                final distanceInMeters = _distance.as(
                  LengthUnit.Meter,
                  center,
                  reportPoint,
                );

                return distanceInMeters <= radiusKm * 1000;
              })
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

          return reports;
        });
  }

  // Method baru: cek snapshot sekali, tanpa stream
  Future<bool> hasActiveReports({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
  }) async {
    final center = LatLng(lat, lng);

    final snapshot = await _firestore
        .collection('reports')
        .where('expires_at', isGreaterThan: Timestamp.now())
        .orderBy('expires_at')
        .get();

    return snapshot.docs
        .map((doc) => Report.fromFirestore(doc))
        .any((report) {
          final hasValidPoint =
              report.geoPoint.latitude != 0 || report.geoPoint.longitude != 0;
          if (!hasValidPoint) return false;

          final reportPoint = LatLng(
            report.geoPoint.latitude,
            report.geoPoint.longitude,
          );

          final distanceInMeters = _distance.as(
            LengthUnit.Meter,
            center,
            reportPoint,
          );

          return distanceInMeters <= radiusKm * 1000;
        });
  }
}