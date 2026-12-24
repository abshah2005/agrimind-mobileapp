import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';

/// `/push-devices` (backend ADR-0022). A registration belongs to this sign-in session: signing
/// out, or the session being revoked, stops pushes to the phone.
class PushDevicesRepository {
  PushDevicesRepository(this._dio);

  final Dio _dio;

  /// Registers (or moves to this session) the phone's FCM token. Returns whether the server can
  /// send push at all (`push_configured`; false when it has no FCM key).
  Future<Result<bool>> register({required String token, required String appVersion}) => guardRequest(() async {
        final res = await _dio.post<Object?>(
          '/push-devices',
          data: {'token': token, 'platform': 'android', 'app_version': appVersion},
        );
        return asJson(res.data).boolOrNull('push_configured') ?? true;
      });

  /// Sends the user a test notice at once, even in quiet hours.
  Future<Result<({int devices, bool configured})>> sendTest() => guardRequest(() async {
        final res = await _dio.post<Object?>('/push-devices/test');
        final json = asJson(res.data);
        return (devices: json.intOrNull('devices') ?? 0, configured: json.boolOrNull('push_configured') ?? false);
      });
}

final pushDevicesRepositoryProvider = Provider<PushDevicesRepository>(
  (ref) => PushDevicesRepository(ref.watch(dioProvider)),
);
