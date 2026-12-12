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
        return fromResponse(e.response?.statusCode, e.response?.data);
    }
  }

  static AppException fromResponse(int? status, Object? data) {
    String? code;
    String? message;
    String? messageUr;
    if (data is Map<String, dynamic>) {
      final error = data['error'];
      if (error is Map<String, dynamic>) {
        code = error['code'] as String?;
        message = error['message'] as String?;
        messageUr = error['message_ur'] as String?;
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
      429 =>
        TooManyRequestsException(message ?? 'Too many attempts. Wait a few minutes and try again.', code, messageUr),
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
}
