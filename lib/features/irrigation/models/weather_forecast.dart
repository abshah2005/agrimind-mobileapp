import 'package:flutter/foundation.dart';

import '../../../core/time/day_key.dart';

@immutable
class WeatherDay {
  const WeatherDay({required this.date, required this.rainMm, required this.tempC, required this.et0Mm});

  final DayKey date;
  final double rainMm;
  final double tempC;

  /// Reference evapotranspiration, mm.
  final double et0Mm;
}

/// Daily forecast for a field's location (or the default region when the field has none).
@immutable
class WeatherForecast {
  const WeatherForecast({
    required this.place,
    required this.days,
    required this.isDefaultLocation,
    required this.stale,
    required this.source,
    required this.fetchedAt,
  });

  final String place;
  final List<WeatherDay> days;
  final bool isDefaultLocation;

  /// Every provider failed and this is the last good forecast.
  final bool stale;
  final String source;
  final DateTime fetchedAt;

  double get rainTodayMm => days.isEmpty ? 0 : days[0].rainMm;
  double get rainTomorrowMm => days.length < 2 ? 0 : days[1].rainMm;
  double get rainNext48hMm => rainTodayMm + rainTomorrowMm;
}
