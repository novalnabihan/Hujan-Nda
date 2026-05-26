import 'package:cloud_firestore/cloud_firestore.dart';

class Report {
  final String uid;
  final String id;
  final String displayName;
  final String condition;
  final GeoPoint geoPoint;
  final String geohash;
  final String areaName;
  final DateTime timestamp;
  final DateTime expiresAt;

  Report({
    this.id = '',
    required this.uid,
    required this.displayName,
    required this.condition,
    required this.geoPoint,
    required this.geohash,
    required this.areaName,
    required this.timestamp,
    required this.expiresAt,
  });

  factory Report.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final geo = (data['geo'] as Map<String, dynamic>?) ?? {};

    final geoPoint = geo['geopoint'] as GeoPoint? ?? const GeoPoint(0, 0);
    final geoHash = (geo['geoHash'] ?? '').toString();

    final timestampRaw = data['timestamp'];
    final expiresAtRaw = data['expiresAt'];

    return Report(
      id: doc.id,
      uid: (data['uid'] ?? '').toString(),
      displayName: (data['displayName'] ?? 'Tanpa Nama').toString(),
      condition: (data['condition'] ?? WeatherCondition.cerah).toString(),
      geoPoint: geoPoint,
      geohash: geoHash,
      areaName: (data['areaName'] ?? 'Lokasi tidak diketahui').toString(),
      timestamp: timestampRaw is Timestamp
          ? timestampRaw.toDate()
          : DateTime.now(),
      expiresAt: expiresAtRaw is Timestamp
          ? expiresAtRaw.toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'displayName': displayName,
      'condition': condition,
      'geo': {
        'geopoint': geoPoint,
        'geoHash': geohash,
      },
      'areaName': areaName,
      'timestamp': Timestamp.fromDate(timestamp),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }
}

class WeatherCondition {
  static const String cerah = 'cerah';
  static const String berawan = 'berawan';
  static const String gerimis = 'gerimis';
  static const String hujan = 'hujan';
  static const String hujanLebat = 'hujan_lebat';

  static const List<String> all = [
    cerah,
    berawan,
    gerimis,
    hujan,
    hujanLebat,
  ];

  static String getLabel(String condition) {
    switch (condition) {
      case cerah:
        return 'Cerah';
      case berawan:
        return 'Berawan';
      case gerimis:
        return 'Gerimis';
      case hujan:
        return 'Hujan';
      case hujanLebat:
        return 'Hujan Lebat';
      default:
        return 'Tidak diketahui';
    }
  }

  static String getEmoji(String condition) {
    switch (condition) {
      case cerah:
        return '☀️';
      case berawan:
        return '☁️';
      case gerimis:
        return '🌦️';
      case hujan:
        return '🌧️';
      case hujanLebat:
        return '⛈️';
      default:
        return '❓';
    }
  }
}