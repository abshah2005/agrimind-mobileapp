import 'package:flutter/foundation.dart';

/// What the backend recommends for a field right now (model or rule, safety guards applied).
@immutable
class IrrigationAdvice {
  const IrrigationAdvice({
    required this.fieldId,
    required this.irrigate,
    required this.waterMm,
    required this.waterLitres,
    required this.reason,
    required this.reasonCode,
    required this.method,
    required this.soilMoisture,
    required this.rainTodayMm,
    required this.rainTomorrowMm,
    this.readingSimulated,
    this.readingTime,
  });

  final int fieldId;
  final bool irrigate;
  final double waterMm;
  final int waterLitres;

  /// Backend sentence explaining the decision.
  final String reason;
  final String reasonCode;

  /// "lstm" (model) or "rule".
  final String method;
  final double soilMoisture;
  final double rainTodayMm;
  final double rainTomorrowMm;
  final bool? readingSimulated;
  final DateTime? readingTime;

  double get rainNext48hMm => rainTodayMm + rainTomorrowMm;
}
