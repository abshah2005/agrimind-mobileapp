import 'package:dio/dio.dart';

import '../error/app_exception.dart';
import 'api_error_mapper.dart';

/// Says which app build is calling (backend ADR-0024): `X-App-Platform: android` and
/// `X-App-Version: 0.2.0+17` on every request, so the backend can ask old builds to update. A
/// `426 APP_UPDATE_REQUIRED` answer is reported to [onUpdateRequired], which blocks the app.
class AppHeadersInterceptor extends Interceptor {
  AppHeadersInterceptor({required this.version, required this.onUpdateRequired});

  final String version;
  final void Function(UpdateRequiredException e) onUpdateRequired;

  static const String platform = 'android';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-App-Platform'] = platform;
    options.headers['X-App-Version'] = version;
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 426) {
      final mapped = ApiErrorMapper.fromDio(err);
      if (mapped is UpdateRequiredException) onUpdateRequired(mapped);
    }
    handler.next(err);
  }
}
