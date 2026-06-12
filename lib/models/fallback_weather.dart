class FallbackWeather {
  final String condition;
  final double tempCelsius;
  final String areaLabel;
  final DateTime fetchedAt;
  final double lat;
  final double lng;
  final String cacheKey;

  FallbackWeather({
    required this.condition,
    required this.tempCelsius,
    required this.areaLabel,
    required this.fetchedAt,
    required this.lat,
    required this.lng,
    required this.cacheKey,
  });

  bool get isExpired =>
      DateTime.now().difference(fetchedAt).inMinutes >= 15;
}