import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/fallback_weather.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/report.dart';

class WeatherFallbackService {
  // Ganti dengan API key OpenWeatherMap kamu
  static final String _apiKey = dotenv.env['OPENWEATHER_API_KEY'] ?? '';

  final Map<String, FallbackWeather> _cache = {};

  String buildCacheKey(double lat, double lng) {
    final latStr = lat.toStringAsFixed(2);
    final lngStr = lng.toStringAsFixed(2);
    return '$latStr|$lngStr';
  }

  String _normalizeAreaName(String raw) {
    var name = raw.toLowerCase().trim();

    // Hapus prefix administratif umum
    final prefixes = [
      'kecamatan ',
      'kelurahan ',
      'kec. ',
      'kel. ',
      'kec.',
      'kel.',
      'kabupaten ',
      'kab. ',
      'kab.',
    ];
    for (final prefix in prefixes) {
      if (name.startsWith(prefix)) {
        name = name.substring(prefix.length).trim();
        break;
      }
    }

    // Normalisasi spasi ganda
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();

    return name.isEmpty ? 'unknown' : name;
  }

  FallbackWeather? getCached(String cacheKey) {
    final cached = _cache[cacheKey];
    if (cached == null || cached.isExpired) return null;
    return cached;
  }

  Future<FallbackWeather?> fetchWeather({
    required double lat,
    required double lng,
    required String areaLabel,
    required String cacheKey,
  }) async {
    try {
      final uri = Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather'
        '?lat=$lat&lon=$lng&appid=$_apiKey&units=metric',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      debugPrint('🌤️ OWM status: ${response.statusCode}');
      debugPrint('🌤️ OWM body: ${response.body}');

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final weatherList = json['weather'] as List<dynamic>?;
      final main = json['main'] as Map<String, dynamic>?;

      if (weatherList == null || weatherList.isEmpty) return null;

      final owmId =
          (weatherList.first as Map<String, dynamic>)['id'] as int? ?? 800;
      final temp = (main?['temp'] as num?)?.toDouble() ?? 0.0;

      final condition = _mapOwmIdToCondition(owmId);

      final result = FallbackWeather(
        condition: condition,
        tempCelsius: temp,
        areaLabel: areaLabel,
        fetchedAt: DateTime.now(),
        lat: lat,
        lng: lng,
        cacheKey: cacheKey,
      );

      _cache[cacheKey] = result;
      return result;
    } catch (_) {
      return null;
    }
  }

  // Mapping OWM weather id ke kondisi RainCheck
  String _mapOwmIdToCondition(int id) {
    if (id == 800) return WeatherCondition.cerah;
    if (id >= 801 && id <= 804) return WeatherCondition.berawan;
    if (id >= 300 && id <= 321) return WeatherCondition.gerimis;
    if (id >= 500 && id <= 504) return WeatherCondition.hujan;
    if (id == 511 || (id >= 520 && id <= 531))
      return WeatherCondition.hujanLebat;
    if (id >= 200 && id <= 232) return WeatherCondition.hujanLebat;
    if (id >= 600 && id <= 622) return WeatherCondition.berawan;
    if (id >= 700 && id <= 781) return WeatherCondition.berawan;
    return WeatherCondition.berawan;
  }

  void clearCache() => _cache.clear();
}
