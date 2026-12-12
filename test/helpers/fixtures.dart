import 'package:agrimind/core/time/day_key.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:agrimind/features/quota/quota.dart';

Field field({
  int id = 1,
  String name = 'Raiwind Road Cabbage',
  String crop = 'Cabbage',
  String? deviceId = 'esp32-01',
  bool online = false,
}) =>
    Field(
      id: id,
      name: name,
      crop: crop,
      cropName: crop == 'GreenChilli' ? 'Green chilli' : crop,
      cropDay: 52,
      areaAcre: 2.5,
      sownOn: DayKey.parse('2026-10-20'),
      pumpMode: PumpMode.manual,
      pumpRunning: false,
      deviceId: deviceId,
      deviceOnline: online,
    );

IrrigationAdvice advice({bool irrigate = true, double moisture = 23, double mm = 40, double rainToday = 0}) =>
    IrrigationAdvice(
      fieldId: 1,
      irrigate: irrigate,
      waterMm: irrigate ? mm : 0,
      waterLitres: irrigate ? 404686 : 0,
      reason: irrigate ? 'Soil is dry.' : 'Soil moisture is fine for this crop stage.',
      reasonCode: irrigate ? 'DRY' : 'OK',
      method: 'rule',
      soilMoisture: moisture,
      rainTodayMm: rainToday,
      rainTomorrowMm: 0,
      readingTime: DateTime.utc(2026, 12, 11, 11, 59),
    );

PriceForecast forecast(
        {SellAdvice sell = SellAdvice.sellNow, int daysAhead = 0, int dataAgeDays = 1, String crop = 'Cabbage'}) =>
    PriceForecast(
      crop: crop,
      lastKnownPrice: 9250,
      lastKnownDate: DayKey.parse('2026-12-10'),
      forecastPrice: 9100,
      rangeLow: 8800,
      rangeHigh: 9500,
      unit: 'Rs per 100 kg',
      source: 'AMIS Punjab, Lahore',
      dataAgeDays: dataAgeDays,
      path: [
        PriceDay(date: DayKey.parse('2026-12-11'), median: 9200, low: 8900, high: 9500),
        PriceDay(date: DayKey.parse('2026-12-19'), median: 9100, low: 7148, high: 12424),
      ],
      note: '',
      forecastDate: DayKey.parse('2026-12-19'),
      model: const PriceModelInfo(type: 'naive', label: 'Price stays the same', backtestPicp80: 0.87),
      sellingWindow: SellingWindow(
        advice: sell,
        message: sell == SellAdvice.sellNow ? 'No better day this week.' : 'Prices should rise.',
        daysAhead: daysAhead,
        expectedNetPrice: 9100,
        storageLossPerDayPct: 1.5,
        storageLossAssumed: true,
        sellOn: sell == SellAdvice.wait ? DayKey.parse('2026-12-14') : null,
      ),
    );

const quota = SeasonQuota(
  season: 3,
  seasonLabel: 'Rabi 2026-27',
  water: QuotaUsage(quota: 9000000, used: 2080000, remaining: 6920000, usedPercent: 23.1),
  fertilizer: QuotaUsage(quota: 600, used: 150, remaining: 450, usedPercent: 25),
);
