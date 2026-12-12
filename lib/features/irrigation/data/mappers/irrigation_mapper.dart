import '../../../../core/time/day_key.dart';
import '../../models/irrigation_advice.dart';
import '../../models/policy_result.dart';
import '../../models/weather_forecast.dart';
import '../dto/irrigation_dto.dart';

extension IrrigationAdviceDtoMapper on IrrigationAdviceDto {
  IrrigationAdvice toModel() => IrrigationAdvice(
        fieldId: fieldId,
        irrigate: irrigate,
        waterMm: waterMm,
        waterLitres: waterLitres,
        reason: reason,
        reasonCode: reasonCode,
        method: method,
        soilMoisture: soilMoisture,
        rainTodayMm: rainTodayMm,
        rainTomorrowMm: rainTomorrowMm,
        readingSimulated: sensorSimulated,
        readingTime: sensorTimestamp,
      );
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

extension PolicyResultDtoMapper on PolicyResultDto {
  PolicyResult toModel() => PolicyResult(
        policy: policy,
        waterMm: waterMm,
        stressDays: stressDays,
        wastedMm: wastedMm,
        savingPct: savingPct,
      );
}
