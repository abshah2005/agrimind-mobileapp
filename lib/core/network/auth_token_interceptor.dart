import 'package:dio/dio.dart';

import '../session/token_store.dart';

/// Attaches `Authorization: Bearer <token>` while someone is signed in.
///
/// The backend issues 8-hour tokens with no refresh endpoint, so a 401 on a request that
/// carried a token means the session is over (expired, password changed elsewhere, account
/// deactivated). The interceptor reports it; the auth feature signs out and the router
/// redirects. A failed *login* carries no token and is not affected.
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._store);

  final TokenStore _store;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _store.token;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final sentToken = err.requestOptions.headers.containsKey('Authorization');
    if (err.response?.statusCode == 401 && sentToken) _store.reportUnauthorized();
    handler.next(err);
  }
}
