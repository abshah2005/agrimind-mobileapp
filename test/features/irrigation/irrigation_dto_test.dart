import 'package:agrimind/features/irrigation/data/dto/irrigation_dto.dart';
import 'package:agrimind/features/irrigation/data/mappers/irrigation_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = <String, dynamic>{
    'field_id': 1,
    'irrigate': true,
    'water_mm': 40,
    'water_litres': 404686,
    'method': 'lstm',
    'reason': 'Soil is 2 points below the trigger.',
    'reason_code': 'DRY',
    'rule_mm_for_comparison': 38.5,
    'area_acre': 2.5,
    'inputs': {
      'crop_day': 52,
      'soil_moisture': 23,
      'temp_c': 20,
      'rain_today_mm': 1.3,
      'rain_tomorrow_mm': 0,
      'et0_today_mm': 2.1,
      'et0_tomorrow_mm': 2.0,
      'kc': 0.95,
      'weather_source': 'open-meteo',
    },
    'sensor': {
      'field_id': 1,
      'soil_moisture': 23,
      'temperature': 20,
      'humidity': 56,
      'simulated': true,
      'source': 'simulator',
      'device_id': null,
      'timestamp': '2026-12-11T11:59:00Z',
    },
  };

  test('parses advice with its inputs and reading', () {
    final a = IrrigationAdviceDto.fromJson(json).toModel();
    expect(a.irrigate, isTrue);
    expect(a.waterMm, 40.0);
    expect(a.soilMoisture, 23.0);
    expect(a.rainNext48hMm, closeTo(1.3, 1e-9));
    expect(a.readingSimulated, isTrue);
    expect(a.readingTime, DateTime.utc(2026, 12, 11, 11, 59));
  });

  test('what-if answers have no sensor', () {
    final a = IrrigationAdviceDto.fromJson({...json}..remove('sensor')).toModel();
    expect(a.readingTime, isNull);
    expect(a.readingSimulated, isNull);
  });

  test('missing inputs is a FormatException', () {
    expect(() => IrrigationAdviceDto.fromJson({...json}..remove('inputs')), throwsFormatException);
  });
}
