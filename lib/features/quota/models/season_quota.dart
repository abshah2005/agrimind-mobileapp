import 'package:flutter/foundation.dart';

@immutable
class QuotaUsage {
  const QuotaUsage({required this.quota, required this.used, required this.remaining, required this.usedPercent});

  final int quota;
  final int used;
  final int remaining;
  final double usedPercent;

  double get usedFraction => quota <= 0 ? 0 : (used / quota).clamp(0, 1).toDouble();
}

/// The farmer's season allowance on the quota ledger (water in litres, fertilizer in kg).
@immutable
class SeasonQuota {
  const SeasonQuota({required this.season, required this.seasonLabel, required this.water, required this.fertilizer});

  /// 0 = no quota set yet for this farmer.
  final int season;
  final String seasonLabel;
  final QuotaUsage water;
  final QuotaUsage fertilizer;

  bool get isSet => season != 0 && water.quota > 0;
}
