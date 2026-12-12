import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../../fields/fields.dart';
import '../models/pump_status.dart';
import 'dto/pump_dto.dart';
import 'mappers/pump_mapper.dart';

/// A field's pump. The backend owns every safety rule: a start runs the same decision as
/// automation (soil, weather, quota) and may refuse; the quota check fails closed.
class PumpRepository {
  PumpRepository(this._dio);

  final Dio _dio;

  String _base(int fieldId) => '/fields/$fieldId/pump';

  Future<Result<PumpStatus>> status(int fieldId) => guardRequest(() async {
        final res = await _dio.get<Object?>(_base(fieldId));
        return PumpStatusDto.fromJson(asJson(res.data)).toModel();
      });

  Future<Result<PumpStatus>> setMode(int fieldId, PumpMode mode) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/mode', data: {'mode': mode.name});
        return PumpStatusDto.fromJson(asJson(res.data)).toModel();
      });

  /// Decide now. In automatic mode a START decision also starts the pump.
  Future<Result<PumpActionResult>> checkNow(int fieldId) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/evaluate');
        return PumpActionDto.fromJson(asJson(res.data)).toModel();
      });

  Future<Result<PumpActionResult>> start(int fieldId) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/start');
        return PumpActionDto.fromJson(asJson(res.data)).toModel();
      });

  Future<Result<PumpStopResult>> stop(int fieldId) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/stop');
        return PumpStopDto.fromJson(asJson(res.data)).toModel();
      });
}

final pumpRepositoryProvider = Provider<PumpRepository>((ref) => PumpRepository(ref.watch(dioProvider)));
