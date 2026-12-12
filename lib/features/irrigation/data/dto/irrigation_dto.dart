import '../../../../core/network/json.dart';

/// Wire format of `FieldIrrigationAdviceOut` (GET /fields/{id}/irrigation-advice).
class IrrigationAdviceDto {
  const IrrigationAdviceDto({
    required this.fieldId,
    required this.irrigate,
    required this.waterMm,
    required this.waterLitres,
    required this.reason,
    required this.reasonCode,
    required this.method,
    required this.soilMoisture,
    required this.rainTodayMm,
    required this.rainTomorrowMm,
    this.sensorSimulated,
    this.sensorTimestamp,
  });

  factory IrrigationAdviceDto.fromJson(Json json) {
    final inputs = json.obj('inputs');
    // Left out for what-if requests.
    final sensor = json.objOrNull('sensor');
    return IrrigationAdviceDto(
      fieldId: json.integer('field_id'),
      irrigate: json.boolean('irrigate'),
      waterMm: json.dbl('water_mm'),
      waterLitres: json.intOrNull('water_litres') ?? 0,
      reason: json.strOrNull('reason') ?? '',
      reasonCode: json.strOrNull('reason_code') ?? '',
      method: json.strOrNull('method') ?? 'rule',
      soilMoisture: inputs.dbl('soil_moisture'),
      rainTodayMm: inputs.dblOrNull('rain_today_mm') ?? 0,
      rainTomorrowMm: inputs.dblOrNull('rain_tomorrow_mm') ?? 0,
      sensorSimulated: sensor?.boolOrNull('simulated'),
      sensorTimestamp: sensor?.dateTimeOrNull('timestamp'),
    );
  }

  final int fieldId;
  final bool irrigate;
  final double waterMm;
  final int waterLitres;
  final String reason;
  final String reasonCode;
  final String method;
  final double soilMoisture;
  final double rainTodayMm;
  final double rainTomorrowMm;
  final bool? sensorSimulated;
  final DateTime? sensorTimestamp;
}

/// Wire format of `WeatherOut` (GET /fields/{id}/weather).
class WeatherDto {
  const WeatherDto({
    required this.city,
    required this.days,
    required this.isDefaultLocation,
    required this.stale,
    required this.source,
    required this.fetchedAt,
  });

  factory WeatherDto.fromJson(Json json) => WeatherDto(
        city: json.strOrNull('city') ?? '',
        isDefaultLocation: json.boolOrNull('is_default_location') ?? false,
        stale: json.boolOrNull('stale') ?? false,
        source: json.strOrNull('source') ?? '',
        fetchedAt: json.dateTime('fetched_at'),
        days: [
          for (final d in json.objList('days'))
            (date: d.str('date'), rainMm: d.dbl('rain_mm'), tempC: d.dbl('temp_c'), et0Mm: d.dblOrNull('et0_mm') ?? 0),
        ],
      );

  final String city;
  final List<({String date, double rainMm, double tempC, double et0Mm})> days;
  final bool isDefaultLocation;
  final bool stale;
  final String source;
  final DateTime fetchedAt;
}

/// Wire format of `IrrigationPolicyResult` (GET /model-results → irrigation).
class PolicyResultDto {
  const PolicyResultDto({
    required this.policy,
    required this.waterMm,
    required this.stressDays,
    required this.wastedMm,
    required this.savingPct,
  });

  factory PolicyResultDto.fromJson(Json json) => PolicyResultDto(
        policy: json.str('policy'),
        waterMm: json.dbl('water_mm'),
        stressDays: json.dbl('stress_days'),
        wastedMm: json.dbl('wasted_mm'),
        savingPct: json.dbl('saving_pct'),
      );

  final String policy;
  final double waterMm;
  final double stressDays;
  final double wastedMm;
  final double savingPct;
}
