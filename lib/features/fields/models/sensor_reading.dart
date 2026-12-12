import 'package:flutter/foundation.dart';

/// The latest soil and air reading for a field: from its ESP32 when fresh (< 90 s on the
/// backend), otherwise from the backend's per-field simulator ([simulated]).
@immutable
class SensorReading {
  const SensorReading({
    required this.fieldId,
    required this.soilMoisture,
    required this.temperature,
    required this.humidity,
    required this.simulated,
    required this.timestamp,
  });

  final int fieldId;

  /// % volumetric water content.
  final double soilMoisture;

  /// °C.
  final double temperature;

  /// % relative humidity.
  final double humidity;
  final bool simulated;
  final DateTime timestamp;
}

/// One point of the soil-moisture history (downsampled by the backend to ≤150 points).
@immutable
class SensorPoint {
  const SensorPoint({required this.time, required this.moisture, required this.simulated});

  final DateTime time;
  final double moisture;
  final bool simulated;
}

@immutable
class SensorHistory {
  const SensorHistory({required this.hours, required this.points, required this.simulated});

  final int hours;
  final List<SensorPoint> points;
  final bool simulated;
}
