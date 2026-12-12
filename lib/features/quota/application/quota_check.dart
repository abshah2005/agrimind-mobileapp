import 'package:flutter/foundation.dart';

import '../models/season_quota.dart';

/// Litres in one millimetre of water over one acre (4,046.86 m² × 1 mm).
const double litresPerMmPerAcre = 4046.86;

/// Result of "Check an amount": would this use fit the quota, and what is left after it.
@immutable
class AmountCheck {
  const AmountCheck({required this.fits, required this.leftAfter, required this.leftPercent, required this.overBy});

  final bool fits;
  final int leftAfter;

  /// Share of the season quota left after the use, 0..100.
  final double leftPercent;

  /// How much it exceeds the remaining quota (0 when it fits).
  final int overBy;
}

AmountCheck checkAmount(QuotaUsage usage, int amount) {
  final left = usage.remaining - amount;
  return AmountCheck(
    fits: left >= 0,
    leftAfter: left < 0 ? 0 : left,
    leftPercent: usage.quota <= 0 ? 0 : (left < 0 ? 0 : left / usage.quota * 100),
    overBy: left < 0 ? -left : 0,
  );
}

/// Water depth over a field for [litres].
double litresToMm(int litres, double areaAcre) => areaAcre <= 0 ? 0 : litres / (areaAcre * litresPerMmPerAcre);

/// "About N more waterings at your average": remaining water over the average finished run.
/// Null when there is no history to average.
int? waterings(int remainingLitres, List<int> pastRunLitres) {
  final runs = pastRunLitres.where((l) => l > 0).toList();
  if (runs.isEmpty) return null;
  final average = runs.reduce((a, b) => a + b) / runs.length;
  return (remainingLitres / average).floor();
}
