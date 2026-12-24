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

  static Options? _idempotent(String? key) => key == null ? null : Options(headers: {'Idempotency-Key': key});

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

  /// [idempotencyKey]: one per button press, the same on a retry, so a start the server already
  /// did (the answer was lost) comes back as that run instead of `PUMP_RUNNING` (ADR-0024).
  Future<Result<PumpActionResult>> start(int fieldId, {String? idempotencyKey}) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/start', options: _idempotent(idempotencyKey));
        return PumpActionDto.fromJson(asJson(res.data)).toModel();
      });

  /// [idempotencyKey]: as for [start]; a repeated stop returns the same result.
  Future<Result<PumpStopResult>> stop(int fieldId, {String? idempotencyKey}) => guardRequest(() async {
        final res = await _dio.post<Object?>('${_base(fieldId)}/stop', options: _idempotent(idempotencyKey));
        return PumpStopDto.fromJson(asJson(res.data)).toModel();
      });

  /// `GET /system/status`: whether the background worker runs (pumps start only while it does).
  Future<Result<WorkerStatus>> workerStatus() => guardRequest(() async {
        final res = await _dio.get<Object?>('/system/status');
        final worker = asJson(res.data).obj('worker');
        return WorkerStatus(
            running: worker.str('state') == 'running', lastSeenAt: worker.dateTimeOrNull('last_seen_at'));
      });
}

final pumpRepositoryProvider = Provider<PumpRepository>((ref) => PumpRepository(ref.watch(dioProvider)));
