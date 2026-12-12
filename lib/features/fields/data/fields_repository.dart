import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/field.dart';
import '../models/field_event.dart';
import '../models/sensor_reading.dart';
import 'dto/field_dto.dart';
import 'mappers/field_mapper.dart';

/// Fields and their sensor readings. The backend scopes `/fields` to the signed-in farmer
/// (government accounts see every field) and answers 404 for anyone else's field.
class FieldsRepository {
  FieldsRepository(this._dio);

  final Dio _dio;

  /// Active fields, in the backend's order.
  Future<Result<List<Field>>> list() => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields');
        return [
          for (final item in asJson(res.data).objList('items'))
            if (FieldDto.fromJson(item) case final dto when dto.isActive) dto.toModel(),
        ];
      });

  /// One field with its device status. FieldDetailOut has the list item's fields except
  /// `device_online` / `pump_running`, which come from the device object here.
  Future<Result<FieldDetail>> detail(int fieldId) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId');
        final json = asJson(res.data);
        final device = json.objOrNull('device');
        final dto = FieldDto.fromJson({...json, 'device_online': device?['online'] ?? false});
        return FieldDetail(
            field: dto.toModel(), device: device == null ? null : DeviceStatusDto.fromJson(device).toModel());
      });

  /// Sends only [changes] (API names: `name`, `crop`, `sown_on`, `area_acre`, `location_name`,
  /// `latitude` + `longitude` together; null clears the location values).
  Future<Result<void>> update(int fieldId, Map<String, Object?> changes) => guardRequest(() async {
        await _dio.patch<Object?>('/fields/$fieldId', data: changes);
      });

  /// Removes the field from the farmer's list. Its history is kept on the backend.
  Future<Result<void>> remove(int fieldId) => guardRequest(() async {
        await _dio.delete<Object?>('/fields/$fieldId');
      });

  /// Crop catalogue keys ("Cabbage", "GreenChilli").
  Future<Result<List<String>>> crops() => guardRequest(() async {
        final res = await _dio.get<Object?>('/crops');
        return [for (final c in (asJson(res.data)['crops'] as List<dynamic>? ?? const [])) c as String];
      });

  Future<Result<SensorReading>> sensorReading(int fieldId) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId/sensor-data');
        return SensorDataDto.fromJson(asJson(res.data)).toModel();
      });

  Future<Result<SensorHistory>> sensorHistory(int fieldId, {int hours = 24}) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId/sensor-history', queryParameters: {'hours': hours});
        return SensorHistoryDto.fromJson(asJson(res.data)).toModel();
      });

  /// Recent events, newest first. Field edits (kind `field`) are left out: they are not farm activity.
  Future<Result<List<FieldEvent>>> events(int fieldId, {int limit = 100}) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId/events', queryParameters: {'limit': limit});
        return [
          for (final e in asJson(res.data).objList('items'))
            if (FieldEventDto.fromJson(e) case final dto when dto.kind != 'field') dto.toModel(),
        ];
      });
}

final fieldsRepositoryProvider = Provider<FieldsRepository>((ref) => FieldsRepository(ref.watch(dioProvider)));
