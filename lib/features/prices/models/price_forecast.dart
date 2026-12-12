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
    this.storageLossPerDayPct = 0,
    this.storageLossAssumed = false,
  });

  final SellAdvice advice;
  final String message;
  final String? messageUr;

  /// Trading days from the last price; 0 = sell now.
  final int daysAhead;
  final DayKey? sellOn;
  final int expectedNetPrice;
  final String? withheldReason;

  /// Value lost per day of waiting (wilting, weight loss), %, counted in the advice.
  final double storageLossPerDayPct;

  /// The storage loss is an assumption, not yet checked in the field.
  final bool storageLossAssumed;
}

/// The model serving a crop's forecast.
@immutable
class PriceModelInfo {
  const PriceModelInfo({required this.type, required this.label, this.backtestPicp80, this.problem});

  /// lstm, gru, seasonal_naive, naive.
  final String type;
  final String label;

  /// Share of backtest outcomes inside the 80% range (0..1).
  final double? backtestPicp80;

  /// Why the registered model is not serving, if it is not.
  final String? problem;

  bool get isNaive => type == 'naive';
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
    required this.forecastDate,
    required this.model,
    this.horizonTradingDays = 7,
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

  /// Last day of the forecast path.
  final DayKey forecastDate;
  final PriceModelInfo model;
  final int horizonTradingDays;

  int get change => forecastPrice - lastKnownPrice;

  /// "per 100 kg" from "Rs per 100 kg".
  String get perUnit => unit.replaceFirst(RegExp(r'^Rs\s*', caseSensitive: false), '');
}
