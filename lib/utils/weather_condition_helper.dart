//lib/utils/weather_condition_helper.dart


import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../models/report.dart';
import '../models/weather_maker.dart';

class WeatherConditionHelper {
  /// Hitung kondisi mayoritas dari list Report.
  /// Kalau kosong, kembalikan [fallback].
  static String getMajority(
    List<Report> reports, {
    String fallback = WeatherCondition.cerah,
  }) {
    if (reports.isEmpty) return fallback;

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

  /// Hitung kondisi mayoritas dari list Marker (WeatherMarker only).
  static String getMajorityFromMarkers(List<Marker> markers) {
    final reports = markers
        .whereType<WeatherMarker>()
        .map((m) => m.report)
        .toList();

    return getMajority(reports);
  }

  /// Ekstrak list Report dari list Marker (WeatherMarker only).
  static List<Report> extractReports(List<Marker> markers) {
    return markers
        .whereType<WeatherMarker>()
        .map((m) => m.report)
        .toList();
  }

  /// Warna summary card berdasarkan kondisi.
  static Color getSummaryColor(String condition) {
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

  /// Warna cluster marker berdasarkan kondisi.
  static Color getClusterColor(String condition) {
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
}