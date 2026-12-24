import 'dart:convert';

import 'package:dio/dio.dart';

import '../network/json.dart';
import 'token_store.dart';

enum RefreshOutcome {
  /// A new access token is in the store.
  refreshed,

  /// The backend ended the session (`401 SESSION_EXPIRED`): sign out.
  sessionEnded,

  /// No answer (offline, timeout, server error): keep the session and try again later.
  failed,
}

/// Renews the access token with `POST /auth/refresh`, one refresh at a time: concurrent callers
/// share the same Future. That matters, because presenting a refresh token that was replaced
/// more than 30 s ago is treated as theft and revokes the session (backend ADR-0019).
///
/// It uses its own [Dio] without the auth interceptor, so a refresh never triggers a refresh.
class SessionRefresher {
  SessionRefresher(this._store, this._dio);

  static const String path = '/auth/refresh';

  final TokenStore _store;
  final Dio _dio;
  Future<RefreshOutcome>? _inFlight;

  Future<RefreshOutcome> refresh() => _inFlight ??= _run().whenComplete(() => _inFlight = null);

  Future<RefreshOutcome> _run() async {
    final token = _store.refreshToken;
    if (token == null) return RefreshOutcome.sessionEnded;
    try {
      final res = await _dio.post<Object?>(path, data: {'refresh_token': token});
      final body = asJson(res.data);
      final user = body.objOrNull('user');
      // The token may have been replaced while we waited (a sign-out, a new sign-in): drop it.
      if (_store.refreshToken != token) return RefreshOutcome.failed;
      await _store.saveRefresh(
        accessToken: body.str('token'),
        expiresInSeconds: body.intOrNull('expires_in') ?? 900,
        refreshToken: body.strOrNull('refresh_token'),
        userJson: user == null ? null : jsonEncode(user),
      );
      return RefreshOutcome.refreshed;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      return status == 401 || status == 403 ? RefreshOutcome.sessionEnded : RefreshOutcome.failed;
    } on FormatException {
      return RefreshOutcome.failed;
    }
  }
}
