import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import '../models/report.dart';
import 'dart:math';


class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> submitReport(String condition) async{
    final user = _auth.currentUser;
    if (user == null) throw Exception('User tidak login');

    final position = await _getCurrentLocation();

    final areaName = await _getAreaName(position.latitude, position.longitude);

    final geoFirePoint = GeoFirePoint(
      GeoPoint(position.latitude, position.longitude),
    );

    final now = DateTime.now();

    final report = Report(
      uid: user.uid, 
      displayName: user.displayName ?? 'Anonim', 
      condition: condition, 
      geoPoint: GeoPoint(position.latitude, position.longitude), 
      geohash: geoFirePoint.geohash, 
      areaName: areaName, 
      timestamp: now, 
      expiresAt: now.add(const Duration(minutes: 60))
      );

    await _firestore
      .collection('reports')
      .doc(user.uid)
      .set(report.toFirestore());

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

      final lat = basePosition.latitude + latOffset;
      final lng = basePosition.longitude + lngOffset;

      final geoFirePoint = GeoFirePoint(GeoPoint(lat, lng));

      final report = Report(
        uid: 'dummy_user_$i',
        displayName: dummyNames[i % dummyNames.length],
        condition: conditions[random.nextInt(conditions.length)],
        geoPoint: GeoPoint(lat, lng),
        geohash: geoFirePoint.geohash,
        areaName: 'Sekitar Kamu',
        timestamp: now.subtract(Duration(minutes: random.nextInt(30))),
        expiresAt: now.add(const Duration(minutes: 60)),
      );

      final docRef = _firestore.collection('reports').doc('dummy_user_$i');
      batch.set(docRef, report.toFirestore());
    }

    await batch.commit();
  }

  Future<Position> _getCurrentLocation() async{
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled){
      throw Exception ('GPS tidak aktif. Aktifkan lokasi terlebih dahulu.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied){
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied){
        throw Exception ('Izin lokasi ditolak.');
      }
    }
    if (permission == LocationPermission.deniedForever){
      throw Exception('Izin lokasi ditolak permanen. Buka settings untuk mengaktifkan.');
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      )
    );
  }

  Future<String> _getAreaName (double lat, double lng) async{
    try{ 
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return 'Lokasi tidak diketahui';

      final place = placemarks.first;

      final area = place.subLocality?.isNotEmpty == true
          ? place.subLocality!
          : 'Lokasi tidak diketahui';

      return area;
    } catch (e){
      return 'Lokasi tidak diketahui';
    }
  }
}