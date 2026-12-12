import 'package:flutter/foundation.dart';

import '../../../core/time/day_key.dart';

enum SellAdvice {
  sellNow,
  wait,

  /// The backend has no trustworthy advice (old data, weak model); show prices only.
  withheld;

  static SellAdvice parse(String raw) => switch (raw) {
        'sell_now' => SellAdvice.sellNow,
        'wait' => SellAdvice.wait,
        _ => SellAdvice.withheld,
      };
}

@immutable
class SellingWindow {
  const SellingWindow({
    required this.advice,
    required this.message,
    required this.daysAhead,
    required this.expectedNetPrice,
    this.messageUr,
    this.sellOn,
    this.withheldReason,
  });

  final SellAdvice advice;
  final String message;
  final String? messageUr;

  /// Trading days from the last price; 0 = sell now.
  final int daysAhead;
  final DayKey? sellOn;
  final int expectedNetPrice;
  final String? withheldReason;
}

@immutable
class PriceDay {
  const PriceDay({required this.date, required this.median, required this.low, required this.high});

  final DayKey date;
  final int median;
  final int low;
  final int high;
}

/// Mandi price outlook for a crop. Prices are Rs per 100 kg ([unit]).
@immutable
class PriceForecast {
  const PriceForecast({
    required this.crop,
    required this.lastKnownPrice,
    required this.lastKnownDate,
    required this.forecastPrice,
    required this.rangeLow,
    required this.rangeHigh,
    required this.unit,
    required this.source,
    required this.dataAgeDays,
    required this.path,
    required this.sellingWindow,
    required this.note,
  });

  final String crop;
  final int lastKnownPrice;
  final DayKey lastKnownDate;
  final int forecastPrice;
  final int rangeLow;
  final int rangeHigh;
  final String unit;
  final String source;

  /// Days since the last mandi price. Large values mean the data is old.
  final int dataAgeDays;
  final List<PriceDay> path;
  final SellingWindow sellingWindow;
  final String note;
}
