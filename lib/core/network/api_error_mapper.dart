import 'dart:io';

import 'package:dio/dio.dart';

import '../error/app_exception.dart';

/// DioException → AppException.
///
/// Backend error body (every 4xx/5xx, see backend docs/api/README.md):
/// `{"detail": "...", "error": {"code": "FIELD_NOT_FOUND", "message": "...", "message_ur": "..."}}`
abstract final class ApiErrorMapper {
  static AppException fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.cancel:
        return const OperationCancelledException();
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.badCertificate:
        return const InsecureConnectionException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.unknown:
        if (e.error is SocketException || e.error is HttpException) return const NetworkException();
        if (e.error is HandshakeException) return const InsecureConnectionException();
        return UnknownException('We received an unexpected response.', e.error);
      case DioExceptionType.badResponse:
        return fromResponse(e.response?.statusCode, e.response?.data, headers: e.response?.headers);
    }
  }

  static AppException fromResponse(int? status, Object? data, {Headers? headers}) {
    String? code;
    String? message;
    String? messageUr;
    Map<String, dynamic>? details;
    if (data is Map<String, dynamic>) {
      final error = data['error'];
      if (error is Map<String, dynamic>) {
        code = error['code'] as String?;
        message = error['message'] as String?;
        messageUr = error['message_ur'] as String?;
        final d = error['details'];
        if (d is Map<String, dynamic>) details = d;
      }
      final detail = data['detail'];
      if (message == null && detail is String) message = detail;
    }

    return switch (status) {
      400 || 409 || 422 => BadRequestException(
          message ?? 'The request was not accepted.',
          code: code,
          messageUr: messageUr,
          statusCode: status,
        ),
      401 => UnauthorizedException(message ?? 'Your session ended. Please sign in again.', code, messageUr),
      403 => ForbiddenException(message ?? 'Your account cannot do this.', code, messageUr),
      404 => NotFoundException(message ?? 'We could not find that.', code, messageUr),
      // General rate limit: calm, with the wait the server asked for. Sign-in lockouts keep the
      // backend's own message ("Too many attempts ... try again in 15 minutes").
      429 when code == 'RATE_LIMITED' => TooManyRequestsException(
          _waitMessage(_retryAfter(headers, details)),
          code,
          messageUr,
          _retryAfter(headers, details),
        ),
      429 => TooManyRequestsException(
          message ?? 'Too many attempts. Wait a few minutes and try again.',
          code,
          messageUr,
          _retryAfter(headers, details),
        ),
      426 => UpdateRequiredException(
          messageUr: messageUr ?? 'App purani ho gayi hai. Barah-e-karam app update karein.',
          minimumVersion: details?['minimum'] as String?,
          updateUrl: details?['update_url'] as String?,
        ),
      // A body too large: nothing the farmer typed should get there; keep it generic.
      413 => BadRequestException('That was too much to send at once. Try again with less.',
          code: code ?? 'REQUEST_TOO_LARGE', statusCode: 413),
      final int s when s >= 500 => ServerException(
          // Server internals are never shown; only the backend's own safe message.
          message ?? 'Something went wrong on our side. Try again in a moment.',
          s,
          code,
          messageUr,
        ),
      _ => UnknownException('We received an unexpected response (${status ?? 'no status'}).'),
    };
  }

  static Duration? _retryAfter(Headers? headers, Map<String, dynamic>? details) {
    final seconds =
        int.tryParse(headers?.value('retry-after') ?? '') ?? (details?['retry_after_seconds'] as num?)?.toInt();
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }

  static String _waitMessage(Duration? wait) {
    if (wait == null || wait.inSeconds <= 5) return 'Please wait a moment and try again.';
    if (wait.inSeconds < 60) return 'Please wait ${wait.inSeconds} seconds and try again.';
    final minutes = (wait.inSeconds / 60).ceil();
    return 'Please wait ${minutes == 1 ? 'a minute' : '$minutes minutes'} and try again.';
  }
}
