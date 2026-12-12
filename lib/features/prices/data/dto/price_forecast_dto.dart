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
  });

  factory SellingWindowDto.fromJson(Json json) => SellingWindowDto(
        status: json.str('status'),
        message: json.strOrNull('message') ?? '',
        messageUr: json.strOrNull('message_ur'),
        daysAhead: json.intOrNull('days_ahead') ?? 0,
        expectedNetPrice: json.intOrNull('expected_net_price') ?? 0,
        sellOn: json.strOrNull('sell_on'),
        withheldReason: json.strOrNull('withheld_reason'),
      );

  final String status;
  final String message;
  final String? messageUr;
  final int daysAhead;
  final int expectedNetPrice;
  final String? sellOn;
  final String? withheldReason;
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
}
