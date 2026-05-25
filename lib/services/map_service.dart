import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import '../models/report.dart';

class MapService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  //stream laporan cuaca dalam radius x km dari center
  Stream<List<Report>> getNearbyReports ({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
  }){
    final center = GeoFirePoint(GeoPoint(lat, lng));

    return GeoCollectionReference<Map<String, dynamic>>(
      _firestore.collection('reports'),
    ).subscribeWithin(
      center: center, 
      radiusInKm: radiusKm, 
      field: 'geo',
      geopointFrom: (data) => 
        (data['geo']['geopoint'] as GeoPoint),
        strictMode: true,
    ).map((docs){
      final now = DateTime.now();
      return docs
          .map((doc) => Report.fromFirestore(doc))
          .where((report) => report.expiresAt.isAfter(now))
          .toList();
    });
  }
}