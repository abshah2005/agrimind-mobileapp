import '../../../../core/time/day_key.dart';
import '../../models/price_forecast.dart';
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
        path: [for (final p in path) PriceDay(date: DayKey.parse(p.date), median: p.median, low: p.low, high: p.high)],
      );
}
