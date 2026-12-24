import 'package:agrimind/features/fields/data/dto/field_dto.dart';
import 'package:agrimind/features/fields/data/mappers/field_mapper.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = <String, dynamic>{
    'id': 7,
    'name': 'Canal Side Carrots',
    'crop': 'Carrot',
    'crop_name': 'Carrot',
    'crop_day': 31,
    'area_acre': 3, // JSON integer where the API says number
    'sown_on': '2026-11-10',
    'pump_mode': 'auto',
    'pump_running': true,
    'run_status': 'running',
    'device_id': 'esp32-07',
    'device_online': true,
    'farmer_address': '0xabc',
    'is_active': true,
    'latitude': null,
    'longitude': null,
    'location_name': null,
    'owner_username': 'ali.raza',
    'owner_name': 'Ali Raza',
  };

  test('parses a field list item', () {
    final f = FieldDto.fromJson(json).toModel();
    expect(f.id, 7);
    expect(f.areaAcre, 3.0);
    expect(f.pumpMode, PumpMode.auto);
    expect(f.pumpRunning, isTrue);
    expect(f.sownOn.value, '2026-11-10');
    expect(f.readingsSimulated, isFalse);
    expect(f.summary, 'Carrot · 3 acres · sensor online');
    expect(f.ownerUsername, 'ali.raza');
    expect(f.ownerName, 'Ali Raza');
  });

  test('missing optional fields fall back safely', () {
    final minimal = {
      'id': 1,
      'name': 'A',
      'crop': 'Cabbage',
      'area_acre': 2.5,
      'sown_on': '2026-10-01',
    };
    final f = FieldDto.fromJson(minimal).toModel();
    expect(f.cropName, 'Cabbage');
    expect(f.pumpMode, PumpMode.manual);
    expect(f.hasDevice, isFalse);
    expect(f.readingsSimulated, isTrue);
    expect(f.summary, 'Cabbage · 2.5 acres · no sensor');
    expect(f.ownerUsername, isNull);
  });

  test('a wrongly typed required field is a FormatException', () {
    expect(() => FieldDto.fromJson({...json, 'name': 5}), throwsFormatException);
  });

  test('sensor reading: source decides simulated when the flag is missing', () {
    final r = SensorDataDto.fromJson({
      'field_id': 7,
      'soil_moisture': 23,
      'temperature': 20.4,
      'humidity': 56,
      'source': 'esp32',
      'timestamp': '2026-12-11T11:59:00Z',
    }).toModel();
    expect(r.simulated, isFalse);
    expect(r.soilMoisture, 23.0);
    expect(r.timestamp.isUtc, isTrue);
  });
}
