import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/report.dart';

class MapService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Report>> getNearbyReports({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
  }) {
    print('MAP SERVICE KEJALAN');
    print('CENTER: $lat, $lng | radiusKm: $radiusKm');

    return _firestore.collection('reports').snapshots().map((snapshot) {
      final now = DateTime.now();

      print('FIRESTORE DOCS: ${snapshot.docs.length}');
      print('NOW: $now');

      final allReports = <Report>[];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          print('RAW DOC ${doc.id}: $data');

          final report = Report.fromFirestore(doc);

          print(
            'DOC -> ${report.displayName} | '
            '${report.condition} | '
            '${report.areaName} | '
            'timestamp: ${report.timestamp} | '
            'expiresAt: ${report.expiresAt} | '
            'isAfter: ${report.expiresAt.isAfter(now)}',
          );

          allReports.add(report);
        } catch (e, stackTrace) {
          print('ERROR PARSE DOC ${doc.id}: $e');
          print('DATA: ${doc.data()}');
          print('STACK: $stackTrace');
        }
      }

      final activeReports = allReports
          .where((report) => report.expiresAt.isAfter(now))
          .toList();

      print('ACTIVE REPORTS: ${activeReports.length}');

      for (final report in activeReports) {
        print(
          'ACTIVE -> ${report.displayName} | '
          '${report.condition} | '
          '${report.areaName} | '
          '${report.geoPoint.latitude}, ${report.geoPoint.longitude}',
        );
      }

      return activeReports;
    }).handleError((error, stackTrace) {
      print('STREAM ERROR: $error');
      print('STREAM STACK: $stackTrace');
    });
  }
}