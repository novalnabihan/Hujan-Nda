import 'package:cloud_firestore/cloud_firestore.dart';

class Report {
  final String uid;
  final String id;
  final String displayName;
  final String? userInitials;
  final String condition;
  final GeoPoint geoPoint;
  final String geohash;
  final String areaName;
  final DateTime timestamp;
  final DateTime expiresAt;
  final bool? isConsistent;

  Report({
    this.id = '',
    required this.uid,
    required this.displayName,
    this.userInitials,
    required this.condition,
    required this.geoPoint,
    required this.geohash,
    required this.areaName,
    required this.timestamp,
    required this.expiresAt,
    this.isConsistent,
  });

  factory Report.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final geoLegacy = (data['geo'] as Map<String, dynamic>?) ?? {};
    final geoPoint =
        data['coordinates'] is GeoPoint
            ? data['coordinates'] as GeoPoint
            : geoLegacy['geopoint'] is GeoPoint
            ? geoLegacy['geopoint'] as GeoPoint
            : const GeoPoint(0, 0);

    final geohash =
        data['geohash']?.toString() ??
        geoLegacy['geoHash']?.toString() ??
        '';

    final timestampRaw = data['timestamp'];
    final expiresAtRaw = data['expires_at'] ?? data['expiresAt'];

    return Report(
      id: (data['report_id'] ?? doc.id).toString(),
      uid: (data['user_id'] ?? data['uid'] ?? '').toString(),
      displayName:
          (data['display_name'] ?? data['displayName'] ?? 'Tanpa Nama')
              .toString(),
      userInitials: data['user_initials']?.toString(),
      condition: (data['condition'] ?? WeatherCondition.cerah).toString(),
      geoPoint: geoPoint,
      geohash: geohash,
      areaName:
          (data['area_name'] ?? data['areaName'] ?? 'Lokasi tidak diketahui')
              .toString(),
      timestamp:
          timestampRaw is Timestamp ? timestampRaw.toDate() : DateTime.now(),
      expiresAt:
          expiresAtRaw is Timestamp ? expiresAtRaw.toDate() : DateTime.now(),
      isConsistent: data['is_consistent'] is bool
          ? data['is_consistent'] as bool
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'report_id': id,
      'user_id': uid,
      'display_name': displayName,
      'user_initials': userInitials,
      'condition': condition,
      'coordinates': geoPoint,
      'geohash': geohash,
      'area_name': areaName,
      'timestamp': Timestamp.fromDate(timestamp),
      'expires_at': Timestamp.fromDate(expiresAt),
      'is_consistent': isConsistent,

      // transitional compatibility fields
      'uid': uid,
      'displayName': displayName,
      'geo': {
        'geopoint': geoPoint,
        'geoHash': geohash,
      },
      'areaName': areaName,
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