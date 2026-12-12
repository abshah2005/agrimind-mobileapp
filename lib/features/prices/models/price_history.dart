import 'package:flutter/foundation.dart';

import '../../../core/time/day_key.dart';

@immutable
class PricePoint {
  const PricePoint({required this.date, required this.price});

  final DayKey date;

  /// Rs per 100 kg.
  final int price;
}

/// Mandi prices for a crop, oldest first.
@immutable
class PriceHistory {
  const PriceHistory({required this.crop, required this.unit, required this.points});

  final String crop;
  final String unit;
  final List<PricePoint> points;
}
