import '../../../../core/network/json.dart';
import '../../../../core/time/day_key.dart';
import '../../models/irrigation_advice.dart';
import '../../models/weather_forecast.dart';
import '../dto/irrigation_dto.dart';

extension IrrigationAdviceDtoMapper on IrrigationAdviceDto {
  IrrigationAdvice toModel() {
    final i = inputs;
    final s = sensor;
    return IrrigationAdvice(
      fieldId: fieldId,
      irrigate: irrigate,
      waterMm: waterMm,
      waterLitres: waterLitres,
      reason: reason,
      reasonCode: reasonCode,
      method: method,
      soilMoisture: i.dbl('soil_moisture'),
      rainTodayMm: i.dblOrNull('rain_today_mm') ?? 0,
      rainTomorrowMm: i.dblOrNull('rain_tomorrow_mm') ?? 0,
      readingSimulated: s?.boolOrNull('simulated'),
      readingTime: s?.dateTimeOrNull('timestamp'),
    );
  }
}

extension WeatherDtoMapper on WeatherDto {
  WeatherForecast toModel() => WeatherForecast(
        place: city,
        isDefaultLocation: isDefaultLocation,
        stale: stale,
        source: source,
        fetchedAt: fetchedAt,
        days: [
          for (final d in days)
            WeatherDay(date: DayKey.parse(d.date), rainMm: d.rainMm, tempC: d.tempC, et0Mm: d.et0Mm),
        ],
      );
}
