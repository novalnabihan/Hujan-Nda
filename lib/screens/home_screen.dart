import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../services/cooldown_service.dart';
import '../models/report.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../services/map_service.dart';
import '../services/debug_seed_service.dart';
import '../utils/report_freshness_helper.dart';
import '../widgets/area_summary_card.dart';
import '../widgets/cluster_detail_sheet.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/report_detail_sheet.dart';
import '../widgets/weather_filter_chips.dart';

class WeatherMarker extends Marker {
  final Report report;
  final String condition;

  WeatherMarker({
    required this.report,
    required this.condition,
    required super.point,
    required super.width,
    required super.height,
    required super.child,
    super.alignment,
    super.rotate,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final ReportService _reportService = ReportService();
  final MapService _mapService = MapService();
  final DebugSeedService _debugSeedService = DebugSeedService();
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final CooldownService _cooldownService = kDebugMode
      ? CooldownService(duration: const Duration(seconds: 30))
      : CooldownService(duration: const Duration(minutes: 5));

  bool _isSubmitting = false;
  bool _isSearching = false;
  LatLng? _currentPosition;
  String _currentAreaLabel = 'lokasi ini';
  String _selectedFilter = 'semua';

  List<String> get _filterOptions => ['semua', ...WeatherCondition.all];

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
      final fallback = const LatLng(-5.1477, 119.4327);

      if (mounted) {
        setState(() {
          _currentPosition = fallback;
          _currentAreaLabel = 'Makassar';
        });
        _mapController.move(fallback, 13);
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

  Future<void> _generateSeedReports() async {
    if (_currentPosition == null) return;

    try {
      await _debugSeedService.seedWeatherReports(
        centerLat: _currentPosition!.latitude,
        centerLng: _currentPosition!.longitude,
        count: 12,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dummy cuaca berhasil digenerate'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal generate seed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _clearSeedReports() async {
    try {
      await _debugSeedService.clearSeedReports();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dummy cuaca berhasil dihapus'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal hapus seed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _submitReport(String condition) async {
    setState(() => _isSubmitting = true);

    try {
      await _reportService.submitReport(condition);
      await _cooldownService.recordSubmit(); // ← catat cooldown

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

  WeatherMarker _buildMarker(Report report) {
    return WeatherMarker(
      report: report,
      condition: report.condition,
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => ReportDetailSheet(report: report),
      );
    });
  }

  List<Report> _getFilteredReports(List<Report> reports) {
    if (_selectedFilter == 'semua') return reports;
    return reports.where((r) => r.condition == _selectedFilter).toList();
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

  String _getMajorityConditionFromReports(List<Report> reports) {
    if (reports.isEmpty) return WeatherCondition.cerah;

    final counts = <String, int>{};

    for (final report in reports) {
      counts[report.condition] = (counts[report.condition] ?? 0) + 1;
    }

    String majority = counts.keys.first;
    int maxCount = counts[majority] ?? 0;

    counts.forEach((condition, count) {
      if (count > maxCount) {
        majority = condition;
        maxCount = count;
      }
    });

    return majority;
  }

  List<Report> _extractReportsFromMarkers(List<Marker> markers) {
    return markers
        .whereType<WeatherMarker>()
        .map((marker) => marker.report)
        .toList();
  }

  String _getLatestUpdateText(List<Report> reports) {
    if (reports.isEmpty) return 'Belum ada update';

    final latest = reports
        .map((r) => r.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return ReportFreshnessHelper.formatRelativeTime(latest);
  }

  DateTime? _getLatestTimestamp(List<Report> reports) {
    if (reports.isEmpty) return null;

    return reports
        .map((r) => r.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  Future<void> _resetCooldown() async {
    await _cooldownService.resetCooldown();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cooldown direset, bisa lapor sekarang'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showReportSheet() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final remaining = await _cooldownService.getRemainingCooldown();

      if (remaining != null) {
        final label = _cooldownService.formatRemaining(remaining);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text('Bisa lapor lagi dalam $label'),
                ],
              ),
              backgroundColor: Colors.orange.shade700,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return;
      }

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
    });
  }

  String _getMajorityConditionFromMarkers(List<Marker> markers) {
    if (markers.isEmpty) return WeatherCondition.cerah;

    final counts = <String, int>{};

    for (final marker in markers) {
      if (marker is WeatherMarker) {
        final condition = marker.condition;
        counts[condition] = (counts[condition] ?? 0) + 1;
      }
    }

    if (counts.isEmpty) return WeatherCondition.cerah;

    String majority = counts.keys.first;
    int maxCount = counts[majority] ?? 0;

    counts.forEach((condition, count) {
      if (count > maxCount) {
        majority = condition;
        maxCount = count;
      }
    });

    return majority;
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

  Color _getClusterColor(String condition) {
    switch (condition) {
      case WeatherCondition.cerah:
        return const Color(0xFFF5B301);
      case WeatherCondition.berawan:
        return const Color(0xFF90A4AE);
      case WeatherCondition.gerimis:
        return const Color(0xFF4FC3F7);
      case WeatherCondition.hujan:
        return const Color(0xFF1E88E5);
      case WeatherCondition.hujanLebat:
        return const Color(0xFF3949AB);
      default:
        return Colors.grey;
    }
  }

  void _showClusterDetail(List<Marker> markers) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final reports = _extractReportsFromMarkers(markers);
      if (reports.isEmpty) return;

      reports.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      final majority = _getMajorityConditionFromReports(reports);

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => ClusterDetailSheet(
          reports: reports,
          majorityCondition: majority,
          clusterColor: _getClusterColor(majority),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RainCheck'),
        actions: [
          if (kDebugMode)
            PopupMenuButton<String>(
              icon: const Icon(Icons.bug_report_outlined),
              onSelected: (value) {
                if (value == 'seed') {
                  _generateSeedReports();
                } else if (value == 'clear') {
                  _clearSeedReports();
                } else if (value == 'reset_coldown') {
                  _resetCooldown();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'seed',
                  child: Text('Generate Seed Cuaca'),
                ),
                PopupMenuItem(value: 'clear', child: Text('Hapus Seed Dummy')),
                PopupMenuItem(
                  child: Text('Reset Cooldown'),
                  value: 'reset_cooldown',
                ),
              ],
            ),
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
                final allReports = snapshot.data ?? [];
                final reports = _getFilteredReports(allReports);
                final majorityCondition = _getMajorityCondition(reports);
                final latestUpdateText = _getLatestUpdateText(reports);
                final latestTimestamp = _getLatestTimestamp(reports);
                final summaryColor = _getSummaryColor(majorityCondition);

                return Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _currentPosition!,
                        initialZoom: 13,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'com.raincheck.app',
                        ),
                        MarkerClusterLayerWidget(
                          options: MarkerClusterLayerOptions(
                            maxClusterRadius: 45,
                            size: const Size(58, 58),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(50),
                            maxZoom: 15,
                            disableClusteringAtZoom: 15,
                            markers: reports.map(_buildMarker).toList(),
                            onClusterTap: (node) {
                              _showClusterDetail(node.markers);
                            },
                            builder: (context, markers) {
                              final majority = _getMajorityConditionFromMarkers(
                                markers,
                              );
                              final color = _getClusterColor(majority);
                              final emoji = WeatherCondition.getEmoji(majority);

                              return Container(
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 8,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        emoji,
                                        style: const TextStyle(fontSize: 15),
                                      ),
                                      Text(
                                        markers.length.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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
                            HomeSearchBar(
                              controller: _searchController,
                              isSearching: _isSearching,
                              onSearch: _searchLocation,
                            ),
                            const SizedBox(height: 12),
                            WeatherFilterChips(
                              options: _filterOptions,
                              selectedFilter: _selectedFilter,
                              onSelected: (value) {
                                setState(() {
                                  _selectedFilter = value;
                                });
                              },
                            ),
                            const SizedBox(height: 10),
                            const SizedBox(height: 12),
                            AreaSummaryCard(
                              reports: reports,
                              selectedFilter: _selectedFilter,
                              currentAreaLabel: _currentAreaLabel,
                              majorityCondition: majorityCondition,
                              latestUpdateText: latestUpdateText,
                              summaryColor: summaryColor,
                              latestTimestamp: latestTimestamp,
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
