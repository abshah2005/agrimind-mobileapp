import 'package:dio/dio.dart';

import '../session/session_refresher.dart';
import '../session/token_store.dart';

/// Attaches `Authorization: Bearer <access token>` and keeps the token fresh (backend ADR-0019):
///
/// - Before a request: if signed in and the access token is missing or about to expire,
///   refresh first (one refresh at a time, see [SessionRefresher]).
/// - A `401 ACCESS_TOKEN_EXPIRED` on a request that carried a token: refresh, then retry it
///   **once** with the new token.
/// - Any other 401 with a token, or a refresh the backend refuses: the session is over, so
///   [TokenStore.reportUnauthorized] signs the farmer out.
/// - A refresh that gets no answer (offline) is not a sign-out: the request goes on and fails
///   with its own network error, and the session stays for when the network is back.
///
/// `/auth/login`, `/auth/refresh` and `/auth/logout` never trigger a refresh.
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._store, this._refresher, this._retryDio);

  static const Set<String> _sessionPaths = {'/auth/login', SessionRefresher.path, '/auth/logout'};
  static const String _retriedKey = 'auth_retried';

  final TokenStore _store;
  final SessionRefresher _refresher;

  /// Sends the one retry; it has no auth interceptor, so a retry is never retried again.
  final Dio _retryDio;

  static bool _isSessionPath(RequestOptions o) => _sessionPaths.contains(o.path);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isSessionPath(options) && _store.isSignedIn && _store.needsRefresh) {
      final outcome = await _refresher.refresh();
      if (outcome == RefreshOutcome.sessionEnded) _store.reportUnauthorized();
    }
    final token = _store.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final sentToken = options.headers.containsKey('Authorization');
    if (err.response?.statusCode != 401 || !sentToken || _isSessionPath(options)) return handler.next(err);

    final retried = options.extra[_retriedKey] == true;
    if (_errorCode(err) == 'ACCESS_TOKEN_EXPIRED' && !retried) {
      switch (await _refresher.refresh()) {
        case RefreshOutcome.refreshed:
          options
            ..headers['Authorization'] = 'Bearer ${_store.accessToken}'
            ..extra[_retriedKey] = true;
          try {
            return handler.resolve(await _retryDio.fetch<dynamic>(options));
          } on DioException catch (e) {
            if (e.response?.statusCode == 401) _store.reportUnauthorized();
            return handler.next(e);
          }
        case RefreshOutcome.sessionEnded:
          _store.reportUnauthorized();
          return handler.next(err);
        case RefreshOutcome.failed:
          return handler.next(err);
      }
    }
    _store.reportUnauthorized();
    handler.next(err);
  }

  static String? _errorCode(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final error = data['error'];
      if (error is Map<String, dynamic>) return error['code'] as String?;
    }
    return null;
  }
}
