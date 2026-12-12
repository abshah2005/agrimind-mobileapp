import '../../../../core/network/json.dart';

/// Wire format of `FieldIrrigationAdviceOut` (GET /fields/{id}/irrigation-advice).
class IrrigationAdviceDto {
  const IrrigationAdviceDto(this.json);

  factory IrrigationAdviceDto.fromJson(Json json) {
    // Validate the required shape up front so a drifted response fails in the repository.
    json.integer('field_id');
    json.boolean('irrigate');
    json.dbl('water_mm');
    json.obj('inputs');
    return IrrigationAdviceDto(json);
  }

  final Json json;

  int get fieldId => json.integer('field_id');
  bool get irrigate => json.boolean('irrigate');
  double get waterMm => json.dbl('water_mm');
  int get waterLitres => json.intOrNull('water_litres') ?? 0;
  String get reason => json.strOrNull('reason') ?? '';
  String get reasonCode => json.strOrNull('reason_code') ?? '';
  String get method => json.strOrNull('method') ?? 'rule';
  Json get inputs => json.obj('inputs');
  Json? get sensor => json.objOrNull('sensor');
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
