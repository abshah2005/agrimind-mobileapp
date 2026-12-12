import 'package:flutter/foundation.dart';

/// How one forecasting method scored on past data the models never saw.
@immutable
class PriceModelScore {
  const PriceModelScore({
    required this.type,
    required this.folds,
    this.mase,
    this.maeDay7,
    this.picp80,
    this.directionalAccuracy,
  });

  /// lstm, gru, seasonal_naive, naive.
  final String type;
  final int folds;

  /// Error relative to "price stays the same" (1.0 = the same, below 1 = better).
  final double? mase;

  /// Typical miss 7 trading days ahead, Rs.
  final double? maeDay7;

  /// Share of outcomes inside the 80% range (0..1).
  final double? picp80;

  /// Share of days the up/down direction was right (0..1).
  final double? directionalAccuracy;

  bool get isBaseline => type == 'naive';

  String get displayName => switch (type) {
        'naive' => 'Price stays the same',
        'seasonal_naive' => 'Same weeks last year',
        'lstm' => 'LSTM',
        'gru' => 'GRU',
        _ => type,
      };
}

/// The backtest for one crop and which method the API serves.
@immutable
class PriceBacktest {
  const PriceBacktest({required this.crop, required this.served, required this.models});

  final String crop;
  final String served;
  final List<PriceModelScore> models;
}
