import '../../../../core/network/json.dart';

/// Wire format of `SellingWindowOut`.
class SellingWindowDto {
  const SellingWindowDto({
    required this.status,
    required this.message,
    required this.daysAhead,
    required this.expectedNetPrice,
    this.messageUr,
    this.sellOn,
    this.withheldReason,
    this.storageLossPerDayPct = 0,
    this.storageLossAssumed = false,
  });

  factory SellingWindowDto.fromJson(Json json) => SellingWindowDto(
        status: json.str('status'),
        message: json.strOrNull('message') ?? '',
        messageUr: json.strOrNull('message_ur'),
        daysAhead: json.intOrNull('days_ahead') ?? 0,
        expectedNetPrice: json.intOrNull('expected_net_price') ?? 0,
        sellOn: json.strOrNull('sell_on'),
        withheldReason: json.strOrNull('withheld_reason'),
        storageLossPerDayPct: json.dblOrNull('storage_loss_per_day_pct') ?? 0,
        storageLossAssumed: json.boolOrNull('storage_loss_assumed') ?? false,
      );

  final String status;
  final String message;
  final String? messageUr;
  final int daysAhead;
  final int expectedNetPrice;
  final String? sellOn;
  final String? withheldReason;
  final double storageLossPerDayPct;
  final bool storageLossAssumed;
}

/// Wire format of `PriceForecastOut` (GET /predict-price?crop=...).
class PriceForecastDto {
  const PriceForecastDto({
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
    required this.horizonTradingDays,
  });

  factory PriceForecastDto.fromJson(Json json) => PriceForecastDto(
        crop: json.str('crop'),
        lastKnownPrice: json.integer('last_known_price'),
        lastKnownDate: json.str('last_known_date'),
        forecastPrice: json.integer('forecast_price'),
        rangeLow: json.intOrNull('range_low') ?? 0,
        rangeHigh: json.intOrNull('range_high') ?? 0,
        unit: json.strOrNull('unit') ?? 'Rs per 100 kg',
        source: json.strOrNull('source') ?? '',
        dataAgeDays: json.intOrNull('data_age_days') ?? 0,
        note: json.strOrNull('note') ?? '',
        sellingWindow: SellingWindowDto.fromJson(json.obj('selling_window')),
        forecastDate: json.strOrNull('forecast_date') ?? json.str('last_known_date'),
        horizonTradingDays: json.intOrNull('horizon_trading_days') ?? 7,
        model: () {
          final m = json.objOrNull('model') ?? const <String, dynamic>{};
          return (
            type: m.strOrNull('type') ?? json.strOrNull('method') ?? 'naive',
            label: m.strOrNull('label') ?? '',
            picp80: m.dblOrNull('backtest_picp80'),
            problem: m.strOrNull('problem'),
          );
        }(),
        path: [
          for (final p in json.objList('path'))
            (date: p.str('date'), median: p.integer('median'), low: p.integer('low'), high: p.integer('high')),
        ],
      );

  final String crop;
  final int lastKnownPrice;
  final String lastKnownDate;
  final int forecastPrice;
  final int rangeLow;
  final int rangeHigh;
  final String unit;
  final String source;
  final int dataAgeDays;
  final List<({String date, int median, int low, int high})> path;
  final SellingWindowDto sellingWindow;
  final String note;
  final String forecastDate;
  final int horizonTradingDays;
  final ({String type, String label, double? picp80, String? problem}) model;
}

/// Wire format of `PriceHistoryOut` (GET /price-history).
class PriceHistoryDto {
  const PriceHistoryDto({required this.crop, required this.unit, required this.points});

  factory PriceHistoryDto.fromJson(Json json) => PriceHistoryDto(
        crop: json.str('crop'),
        unit: json.strOrNull('unit') ?? 'Rs per 100 kg',
        points: [for (final p in json.objList('points')) (date: p.str('date'), price: p.integer('price'))],
      );

  final String crop;
  final String unit;
  final List<({String date, int price})> points;
}

/// Wire format of one `PriceModelResult` (GET /model-results → price).
class PriceBacktestDto {
  const PriceBacktestDto({required this.crop, required this.served, required this.models});

  factory PriceBacktestDto.fromJson(Json json) => PriceBacktestDto(
        crop: json.str('crop'),
        served: json.strOrNull('served') ?? 'naive',
        models: [
          for (final m in json.objList('models'))
            (
              type: m.str('model_type'),
              mase: m.dblOrNull('mase'),
              maeDay7: m.dblOrNull('mae_day7'),
              picp80: m.dblOrNull('picp80'),
              directional: m.dblOrNull('directional_accuracy'),
              folds: m.intOrNull('folds') ?? 0,
            ),
        ],
      );

  final String crop;
  final String served;
  final List<({String type, double? mase, double? maeDay7, double? picp80, double? directional, int folds})> models;
}
