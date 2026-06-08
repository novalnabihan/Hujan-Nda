//lib/models/weather_maker.dart

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'report.dart';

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