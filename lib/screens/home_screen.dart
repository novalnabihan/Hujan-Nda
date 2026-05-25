import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../services/map_service.dart';
import '../models/report.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final ReportService _reportService = ReportService();
  final MapService _mapService = MapService();
  final MapController _mapController = MapController();
  final User? _user = FirebaseAuth.instance.currentUser;

  bool _isSubmitting = false;
  LatLng? _currentPosition;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_currentPosition!, 13);
      }
    } catch (_) {
      // Default ke Jakarta kalau GPS gagal
      setState(() {
        _currentPosition = const LatLng(-5.23008, 119.50210);
      });
    }
  }

  void _showReportSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cuaca sekarang di sini?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...WeatherCondition.all.map((condition) {
                return ListTile(
                  leading: Text(
                    WeatherCondition.getEmoji(condition),
                    style: const TextStyle(fontSize: 28),
                  ),
                  title: Text(WeatherCondition.getLabel(condition)),
                  onTap: () {
                    Navigator.pop(context);
                    _submitReport(condition);
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitReport(String condition) async {
    setState(() => _isSubmitting = true);
    try {
      await _reportService.submitReport(condition);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${WeatherCondition.getEmoji(condition)} Laporan terkirim!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal kirim laporan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Buat marker berdasarkan kondisi cuaca
  Marker _buildMarker(Report report) {
    return Marker(
      point: LatLng(report.geoPoint.latitude, report.geoPoint.longitude),
      width: 60,
      height: 70,
      child: GestureDetector(
        onTap: () => _showReportDetail(report),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                WeatherCondition.getEmoji(report.condition),
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                report.areaName,
                style: const TextStyle(color: Colors.white, fontSize: 9),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDetail(Report report) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final timeAgo = DateTime.now().difference(report.timestamp);
        final minsAgo = timeAgo.inMinutes;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    WeatherCondition.getEmoji(report.condition),
                    style: const TextStyle(fontSize: 40),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        WeatherCondition.getLabel(report.condition),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        report.areaName,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Dilaporkan oleh: ${report.displayName}'),
              Text('$minsAgo menit yang lalu'),
              Text(
                'Berlaku hingga: ${report.expiresAt.hour}:${report.expiresAt.minute.toString().padLeft(2, '0')}',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RainCheck'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _authService.signOut(),
          ),
        ],
      ),
      body: _currentPosition == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<Report>>(
              stream: _mapService.getNearbyReports(
                lat: _currentPosition!.latitude,
                lng: _currentPosition!.longitude,
              ),
              builder: (context, snapshot) {
                final reports = snapshot.data ?? [];
                return FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPosition!,
                    initialZoom: 13,
                  ),
                  children: [
                    // Layer tile OpenStreetMap
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.raincheck',
                    ),
                    // Layer marker laporan
                    MarkerLayer(markers: reports.map(_buildMarker).toList()),
                    // Marker posisi user
                    if (_currentPosition != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _currentPosition!,
                            width: 20,
                            height: 20,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A73E8),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                );
              },
            ),
      // FAB tombol laporan
      floatingActionButton: _isSubmitting
          ? const FloatingActionButton(
              onPressed: null,
              child: CircularProgressIndicator(color: Colors.white),
            )
          : FloatingActionButton.extended(
              onPressed: _showReportSheet,
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text('Laporkan'),
              backgroundColor: const Color(0xFF1A73E8),
              foregroundColor: Colors.white,
            ),
    );
  }
}
