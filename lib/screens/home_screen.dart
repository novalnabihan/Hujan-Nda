import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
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

  final TextEditingController _searchController = TextEditingController();

  bool _isSubmitting = false;
  bool _isSearching = false;
  LatLng? _currentPosition;
  String _currentAreaLabel = 'lokasi ini';

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final target = LatLng(position.latitude, position.longitude);

      if (mounted) {
        setState(() {
          _currentPosition = target;
          _currentAreaLabel = 'lokasi saya';
        });
        _mapController.move(target, 13);
      }
    } catch (_) {
      final fallback = const LatLng(-5.1477, 119.4327); // Makassar

      if (mounted) {
        setState(() {
          _currentPosition = fallback;
          _currentAreaLabel = 'Makassar';
        });
      }
    }
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _isSearching = true);

    try {
      final results = await locationFromAddress(query);

      if (results.isNotEmpty) {
        final result = results.first;
        final target = LatLng(result.latitude, result.longitude);

        setState(() {
          _currentPosition = target;
          _currentAreaLabel = query;
        });

        _mapController.move(target, 13);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Menampilkan cuaca di $query'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lokasi tidak ditemukan'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencari lokasi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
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
                'Cuaca sekarang di tempatmu?',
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

  Marker _buildMarker(Report report) {
    return Marker(
      point: LatLng(report.geoPoint.latitude, report.geoPoint.longitude),
      width: 72,
      height: 78,
      child: GestureDetector(
        onTap: () => _showReportDetail(report),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                WeatherCondition.getEmoji(report.condition),
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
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
        final difference = DateTime.now().difference(report.timestamp);
        final minsAgo = difference.inMinutes;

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
                'Berlaku hingga: '
                '${report.expiresAt.hour.toString().padLeft(2, '0')}:'
                '${report.expiresAt.minute.toString().padLeft(2, '0')}',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  String _getMajorityCondition(List<Report> reports) {
    if (reports.isEmpty) return '-';

    final counts = <String, int>{};

    for (final report in reports) {
      counts[report.condition] = (counts[report.condition] ?? 0) + 1;
    }

    String majority = reports.first.condition;
    int maxCount = counts[majority] ?? 0;

    counts.forEach((condition, count) {
      if (count > maxCount) {
        majority = condition;
        maxCount = count;
      }
    });

    return majority;
  }

  String _getLatestUpdateText(List<Report> reports) {
    if (reports.isEmpty) return 'Belum ada update';

    final latest = reports
        .map((r) => r.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    final diff = DateTime.now().difference(latest);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';

    return '${diff.inDays} hari lalu';
  }

  Color _getSummaryColor(String condition) {
    switch (condition) {
      case WeatherCondition.cerah:
        return Colors.orange;
      case WeatherCondition.berawan:
        return Colors.blueGrey;
      case WeatherCondition.gerimis:
        return Colors.lightBlue;
      case WeatherCondition.hujan:
        return Colors.blue;
      case WeatherCondition.hujanLebat:
        return Colors.indigo;
      default:
        return Colors.grey;
    }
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
                final majorityCondition = _getMajorityCondition(reports);
                final latestUpdateText = _getLatestUpdateText(reports);
                final summaryColor = _getSummaryColor(majorityCondition);

                return Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _currentPosition!,
                        initialZoom: 13,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'com.raincheck.app',
                        ),
                        MarkerLayer(
                          markers: reports.map(_buildMarker).toList(),
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _currentPosition!,
                              width: 24,
                              height: 24,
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
                    ),

                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 12),
                                  const Icon(Icons.search, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      textInputAction: TextInputAction.search,
                                      onSubmitted: (_) => _searchLocation(),
                                      decoration: const InputDecoration(
                                        hintText: 'Cari lokasi tujuan...',
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  _isSearching
                                      ? const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      : IconButton(
                                          icon: const Icon(
                                            Icons.arrow_forward_rounded,
                                          ),
                                          onPressed: _searchLocation,
                                        ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: reports.isEmpty
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Belum ada laporan aktif di area $_currentAreaLabel',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Coba cari area lain atau jadi yang pertama melaporkan.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${reports.length} laporan aktif di area $_currentAreaLabel',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: summaryColor.withOpacity(
                                                  0.12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '${WeatherCondition.getEmoji(majorityCondition)} Mayoritas ${WeatherCondition.getLabel(majorityCondition)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: summaryColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Update terbaru $latestUpdateText',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[700],
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'my_location',
            mini: true,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1A73E8),
            onPressed: _initLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 12),
          _isSubmitting
              ? const FloatingActionButton(
                  heroTag: 'submit_loading',
                  onPressed: null,
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : FloatingActionButton.extended(
                  heroTag: 'submit_report',
                  onPressed: _showReportSheet,
                  icon: const Icon(Icons.add_location_alt_rounded),
                  label: const Text('Laporkan'),
                  backgroundColor: const Color(0xFF1A73E8),
                  foregroundColor: Colors.white,
                ),
        ],
      ),
    );
  }
}
