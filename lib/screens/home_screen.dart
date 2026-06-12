import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../models/fallback_weather.dart';
import '../services/weather_fallback_service.dart';
import 'profile_screen.dart';
import 'public_contributor_screen.dart';
import '../models/report.dart';
import '../models/weather_maker.dart';
import '../services/auth_service.dart';
import '../services/cooldown_service.dart';
import '../services/debug_seed_service.dart';
import '../services/map_service.dart';
import '../services/report_service.dart';
import '../utils/report_freshness_helper.dart';
import '../utils/weather_condition_helper.dart';
import '../widgets/area_summary_card.dart';
import '../widgets/cluster_detail_sheet.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/report_detail_sheet.dart';
import '../widgets/weather_filter_chips.dart';
import '../widgets/fallback_weather_marker.dart';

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

  final WeatherFallbackService _fallbackService = WeatherFallbackService();
  final List<FallbackWeather> _fallbackMarkers = [];
  Timer? _mapIdleDebounce;
  bool _isFetchingFallback = false;

  final CooldownService _cooldownService = kDebugMode
      ? CooldownService(duration: const Duration(seconds: 30))
      : CooldownService(duration: const Duration(minutes: 30));

  static const LatLng _fallbackCenter = LatLng(-5.1477, 119.4327);

  bool _isSubmitting = false;
  bool _isSearching = false;
  bool _isReportSheetOpen = false;
  bool _hasResolvedInitialLocation = false;

  LatLng? _userLocation;
  LatLng? _mapCenter;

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
    _mapIdleDebounce;
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final target = LatLng(position.latitude, position.longitude);

      if (!mounted) return;

      setState(() {
        _userLocation = target;
        _mapCenter = target;
        _currentAreaLabel = 'lokasi saya';
        _hasResolvedInitialLocation = true;
      });

      _mapController.move(target, 13);
      _onMapIdle(target);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _userLocation = null;
        _mapCenter = _fallbackCenter;
        _currentAreaLabel = 'Makassar';
        _hasResolvedInitialLocation = true;
      });

      _mapController.move(_fallbackCenter, 13);
      _onMapIdle(_fallbackCenter);
    }
  }

  Future<void> _recenterToUserLocation() async {
    if (_userLocation != null) {
      setState(() {
        _mapCenter = _userLocation;
        _currentAreaLabel = 'lokasi saya';
      });
      _mapController.move(_userLocation!, 13);
      return;
    }

    await _initLocation();
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _isSearching = true);

    try {
      final results = await locationFromAddress(query);

      if (results.isNotEmpty) {
        final target = LatLng(results.first.latitude, results.first.longitude);

        if (!mounted) return;

        setState(() {
          _mapCenter = target;
          _currentAreaLabel = query;
        });

        _mapController.move(target, 13);

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Menampilkan cuaca di $query'),
              duration: const Duration(seconds: 2),
            ),
          );
      } else {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Lokasi tidak ditemukan'),
              backgroundColor: Colors.orange,
            ),
          );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mencari lokasi: ${_friendlyError(e)}'),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _showReportSheet() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final remaining = await _cooldownService.getRemainingCooldown();

      if (remaining != null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bisa lapor lagi dalam '
                      '${_cooldownService.formatRemaining(remaining)}',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange.shade700,
              duration: const Duration(seconds: 3),
            ),
          );
        return;
      }

      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => Padding(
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
              ...WeatherCondition.all.map(
                (condition) => ListTile(
                  leading: Text(
                    WeatherCondition.getEmoji(condition),
                    style: const TextStyle(fontSize: 28),
                  ),
                  title: Text(WeatherCondition.getLabel(condition)),
                  onTap: () {
                    Navigator.pop(context);
                    _submitReport(condition);
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _submitReport(String condition) async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      await _reportService.submitReport(condition);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${WeatherCondition.getEmoji(condition)} Laporan terkirim!',
            ),
            backgroundColor: Colors.green,
          ),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_friendlyError(e)),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.replaceFirst('Exception: ', '');
    }
    return text;
  }

  WeatherMarker _buildMarker(Report report) {
    return WeatherMarker(
      report: report,
      condition: report.condition,
      point: LatLng(report.geoPoint.latitude, report.geoPoint.longitude),
      width: 72,
      height: 78,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_isReportSheetOpen) return;
          _showReportDetail(report);
        },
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
              constraints: const BoxConstraints(maxWidth: 70),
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

  Future<void> _showReportDetail(Report report) async {
    if (!mounted || _isReportSheetOpen) return;

    setState(() {
      _isReportSheetOpen = true;
    });

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => ReportDetailSheet(
          report: report,
          onContributorTap: () {
            Navigator.pop(context);
            _openContributorProfile(report);
          },
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isReportSheetOpen = false;
        });
      }
    }
  }

  void _onMapIdle(LatLng center) {
  _mapIdleDebounce?.cancel();
  _mapIdleDebounce = Timer(const Duration(milliseconds: 600), () async {
    debugPrint(
          '🗺️ map idle triggered: ${center.latitude}, ${center.longitude}',
        );
    if (!mounted) return;

    // Hapus marker expired
    _fallbackMarkers.removeWhere((m) => m.isExpired);

    // Reverse geocode center untuk dapat area label yang akurat
    String areaLabel;
    try {
      final placemarks = await placemarkFromCoordinates(
        center.latitude,
        center.longitude,
      );
      final place = placemarks.firstOrNull;
      areaLabel = place?.subLocality ??
          place?.locality ??
          place?.administrativeArea ??
          '${center.latitude.toStringAsFixed(2)},${center.longitude.toStringAsFixed(2)}';
    } catch (_) {
      areaLabel =
          '${center.latitude.toStringAsFixed(2)},${center.longitude.toStringAsFixed(2)}';
    }

    // Update label di state supaya UI top bar juga ikut
    if (mounted) setState(() => _currentAreaLabel = areaLabel);

    // Area yang sama sudah ada markernya? Skip
    final alreadyExists = _fallbackMarkers.any(
      (m) => _normalizeArea(m.areaLabel) == _normalizeArea(areaLabel),
    );
    if (alreadyExists) return;

    final cacheKey = _fallbackService.buildCacheKey(
      center.latitude,
      center.longitude,
    );

    final cached = _fallbackService.getCached(cacheKey);
    if (cached != null) {
      if (mounted) setState(() => _fallbackMarkers.add(cached));
      return;
    }

    final hasReports = await _mapService.hasActiveReports(
      lat: center.latitude,
      lng: center.longitude,
    );
    if (hasReports) return;

    if (mounted) setState(() => _isFetchingFallback = true);

    final result = await _fallbackService.fetchWeather(
      lat: center.latitude,
      lng: center.longitude,
      areaLabel: areaLabel,
      cacheKey: cacheKey,
    );

    if (mounted) {
      setState(() {
        if (result != null) _fallbackMarkers.add(result);
        _isFetchingFallback = false;
      });
    }
  });
}

  
// Normalisasi sederhana supaya "Panakkukang" == "Kec. Panakkukang"
String _normalizeArea(String raw) {
  var s = raw.toLowerCase().trim();
  for (final prefix in ['kecamatan ', 'kelurahan ', 'kec. ', 'kel. ', 'kab. ', 'kabupaten ']) {
    if (s.startsWith(prefix)) {
      s = s.substring(prefix.length).trim();
      break;
    }
  }
  return s;
}

  void _openContributorProfile(Report report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicContributorScreen(
          contributorUid: report.uid,
          displayNameFallback: report.displayName,
        ),
      ),
    );
  }

  void _showClusterDetail(List<Marker> markers) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final reports = WeatherConditionHelper.extractReports(markers);
      if (reports.isEmpty) return;

      reports.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      final majority = WeatherConditionHelper.getMajority(reports);

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => ClusterDetailSheet(
          reports: reports,
          majorityCondition: majority,
          clusterColor: WeatherConditionHelper.getClusterColor(majority),
        ),
      );
    });
  }

  List<Report> _getFilteredReports(List<Report> reports) {
    if (_selectedFilter == 'semua') return reports;
    return reports.where((r) => r.condition == _selectedFilter).toList();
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

  String _buildClusterKey(List<Report> reports) {
    final sorted = [...reports]..sort((a, b) => a.id.compareTo(b.id));

    return sorted
        .map((r) => '${r.id}_${r.expiresAt.millisecondsSinceEpoch}')
        .join('|');
  }

  Future<void> _generateSeedReports() async {
    final center = _mapCenter;
    if (center == null) return;

    try {
      await _debugSeedService.seedWeatherReports(
        centerLat: center.latitude,
        centerLng: center.longitude,
        count: 12,
      );

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Dummy cuaca berhasil digenerate'),
              backgroundColor: Colors.green,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Gagal generate seed: ${_friendlyError(e)}'),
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
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Dummy cuaca berhasil dihapus'),
              backgroundColor: Colors.orange,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Gagal hapus seed: ${_friendlyError(e)}'),
              backgroundColor: Colors.red,
            ),
          );
      }
    }
  }

  Future<void> _resetCooldown() async {
    await _cooldownService.resetCooldown();

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Cooldown direset, bisa lapor sekarang'),
            backgroundColor: Colors.green,
          ),
        );
    }
  }

  void _openProfileScreen() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()));
  }

  void _handleDebugMenu(String value) {
    switch (value) {
      case 'seed':
        _generateSeedReports();
        break;
      case 'clear':
        _clearSeedReports();
        break;
      case 'reset_cooldown':
        _resetCooldown();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasResolvedInitialLocation || _mapCenter == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F8FB),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: StreamBuilder<List<Report>>(
        stream: _mapService.getNearbyReports(
          lat: _mapCenter!.latitude,
          lng: _mapCenter!.longitude,
        ),
        builder: (context, snapshot) {
          final allReports = snapshot.data ?? [];
          final reports = _getFilteredReports(allReports);
          final majority = WeatherConditionHelper.getMajority(
            reports,
            fallback: '-',
          );
          final summaryColor = WeatherConditionHelper.getSummaryColor(majority);
          final clusterKey = _buildClusterKey(reports);

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _mapCenter!,
                  initialZoom: 13,
                  onPositionChanged: (position, hasGesture) {
                    if (!hasGesture) return;
                    _onMapIdle(position.center);
                  },
                  interactionOptions: const InteractionOptions(
                    flags:
                        InteractiveFlag.all &
                        ~InteractiveFlag.rotate &
                        ~InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.raincheck.app',
                  ),
                  if (_userLocation != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _userLocation!,
                          width: 18,
                          height: 18,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A73E8),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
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
                        ),
                      ],
                    ),
                  MarkerClusterLayerWidget(
                    key: ValueKey(clusterKey),
                    options: MarkerClusterLayerOptions(
                      maxClusterRadius: 45,
                      size: const Size(58, 58),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(50),
                      maxZoom: 15,
                      disableClusteringAtZoom: 15,
                      markers: reports.map(_buildMarker).toList(),
                      onClusterTap: (node) => _showClusterDetail(node.markers),
                      builder: (context, markers) {
                        final markerMajority =
                            WeatherConditionHelper.getMajorityFromMarkers(
                              markers,
                            );
                        final color = WeatherConditionHelper.getClusterColor(
                          markerMajority,
                        );

                        return Container(
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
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
                                  WeatherCondition.getEmoji(markerMajority),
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
                  if (_fallbackMarkers.isNotEmpty)
                    MarkerLayer(
                      markers: _fallbackMarkers
                          .map(
                            (fw) => Marker(
                              point: LatLng(fw.lat, fw.lng),
                              width: 72,
                              height: 78,
                              child: FallbackWeatherMarker(weather: fw),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),

              // EXISTING — loading indicator fallback (opsional, saat fetching)
              if (_isFetchingFallback)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 188,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Mengambil prakiraan...',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    children: [
                      HomeTopBar(
                        activeAreaLabel: _currentAreaLabel,
                        onProfileTap: _openProfileScreen,
                        onLogoutTap: () => _authService.signOut(),
                        onDebugSelected: _handleDebugMenu,
                      ),
                      const SizedBox(height: 12),
                      HomeSearchBar(
                        controller: _searchController,
                        isSearching: _isSearching,
                        onSearch: _searchLocation,
                      ),
                      const SizedBox(height: 12),
                      WeatherFilterChips(
                        options: _filterOptions,
                        selectedFilter: _selectedFilter,
                        onSelected: (value) =>
                            setState(() => _selectedFilter = value),
                      ),
                      const SizedBox(height: 10),
                      // AreaSummaryCard(
                      //   reports: reports,
                      //   selectedFilter: _selectedFilter,
                      //   currentAreaLabel: _currentAreaLabel,
                      //   majorityCondition: majority,
                      //   latestUpdateText: _getLatestUpdateText(reports),
                      //   summaryColor: summaryColor,
                      //   latestTimestamp: _getLatestTimestamp(reports),
                      // ),
                      // ────────────────────────────────────────────────────────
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
            onPressed: _recenterToUserLocation,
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
