import '../../../../core/time/day_key.dart';
import '../../models/price_backtest.dart';
import '../../models/price_forecast.dart';
import '../../models/price_history.dart';
import '../dto/price_forecast_dto.dart';

extension SellingWindowDtoMapper on SellingWindowDto {
  SellingWindow toModel() => SellingWindow(
        advice: SellAdvice.parse(status),
        message: message,
        messageUr: messageUr,
        daysAhead: daysAhead,
        expectedNetPrice: expectedNetPrice,
        sellOn: sellOn == null ? null : DayKey.parse(sellOn!),
        withheldReason: withheldReason,
        storageLossPerDayPct: storageLossPerDayPct,
        storageLossAssumed: storageLossAssumed,
      );
}

extension PriceForecastDtoMapper on PriceForecastDto {
  PriceForecast toModel() => PriceForecast(
        crop: crop,
        lastKnownPrice: lastKnownPrice,
        lastKnownDate: DayKey.parse(lastKnownDate),
        forecastPrice: forecastPrice,
        rangeLow: rangeLow,
        rangeHigh: rangeHigh,
        unit: unit,
        source: source,
        dataAgeDays: dataAgeDays,
        note: note,
        sellingWindow: sellingWindow.toModel(),
        forecastDate: DayKey.parse(forecastDate),
        horizonTradingDays: horizonTradingDays,
        model:
            PriceModelInfo(type: model.type, label: model.label, backtestPicp80: model.picp80, problem: model.problem),
        path: [for (final p in path) PriceDay(date: DayKey.parse(p.date), median: p.median, low: p.low, high: p.high)],
      );
}

extension PriceHistoryDtoMapper on PriceHistoryDto {
  PriceHistory toModel() => PriceHistory(
        crop: crop,
        unit: unit,
        points: [for (final p in points) PricePoint(date: DayKey.parse(p.date), price: p.price)],
      );
}

extension PriceBacktestDtoMapper on PriceBacktestDto {
  PriceBacktest toModel() => PriceBacktest(
        crop: crop,
        served: served,
        models: [
          for (final m in models)
            PriceModelScore(
              type: m.type,
              folds: m.folds,
              mase: m.mase,
              maeDay7: m.maeDay7,
              picp80: m.picp80,
              directionalAccuracy: m.directional,
            ),
        ],
      );
}
