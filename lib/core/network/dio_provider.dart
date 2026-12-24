import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../platform/app_version.dart';
import '../session/session_refresher.dart';
import '../session/token_store.dart';
import 'app_headers_interceptor.dart';
import 'app_update_gate.dart';
import 'auth_token_interceptor.dart';
import 'debug_log_interceptor.dart';

/// Options every AgriMind client shares (the main one and the bare session client).
BaseOptions agrimindBaseOptions() => BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {'Accept': 'application/json'},
    );

/// The app build headers on both clients; a 426 opens the update gate.
AppHeadersInterceptor _appHeaders(Ref ref) => AppHeadersInterceptor(
      version: ref.watch(appVersionProvider).toString(),
      onUpdateRequired: (e) => ref.read(appUpdateGateProvider.notifier).require(e),
    );

/// A client without the auth interceptor: refreshes and the one retry after a refresh go
/// through it, so they can never loop.
final sessionDioProvider = Provider<Dio>((ref) {
  final dio = Dio(agrimindBaseOptions())..interceptors.add(_appHeaders(ref));
  if (kDebugMode) dio.interceptors.add(DebugLogInterceptor());
  ref.onDispose(dio.close);
  return dio;
});

final sessionRefresherProvider = Provider<SessionRefresher>(
  (ref) => SessionRefresher(ref.watch(tokenStoreProvider), ref.watch(sessionDioProvider)),
);

/// The one HTTP client for the AgriMind backend. Repositories get it from here.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(agrimindBaseOptions())..interceptors.add(_appHeaders(ref));
  dio.interceptors.add(
    AuthTokenInterceptor(
        ref.watch(tokenStoreProvider), ref.watch(sessionRefresherProvider), ref.watch(sessionDioProvider)),
  );
  if (kDebugMode) dio.interceptors.add(DebugLogInterceptor());
  ref.onDispose(dio.close);
  return dio;
});
