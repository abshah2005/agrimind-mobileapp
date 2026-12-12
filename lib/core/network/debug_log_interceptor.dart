import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// One line per request, debug builds only. Never logs headers, bodies or tokens.
/// The backend's X-Request-ID is printed so a failure can be matched with its log line.
class DebugLogInterceptor extends Interceptor {
  static const String _startedAt = 'startedAt';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startedAt] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _log(response.requestOptions, response.statusCode, response.headers.value('x-request-id'));
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions, err.response?.statusCode ?? err.type.name, err.response?.headers.value('x-request-id'));
    handler.next(err);
  }

  void _log(RequestOptions o, Object? status, String? requestId) {
    final started = o.extra[_startedAt] as int?;
    final ms = started == null ? '?' : '${DateTime.now().millisecondsSinceEpoch - started}';
    debugPrint('[api] ${o.method} ${o.path} → $status (${ms}ms)${requestId == null ? '' : ' id=$requestId'}');
  }
}
