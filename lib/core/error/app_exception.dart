import 'package:flutter/foundation.dart';

/// The error hierarchy the UI understands. Repositories turn every failure into one of these
/// (see `guardRequest`), so screens never see Dio types, status codes or stack traces.
///
/// [message] is always safe to show. [messageUr] is the backend's Roman Urdu message for
/// farmers, when it sent one. [code] is the backend's stable error code (`FIELD_NOT_FOUND`,
/// `QUOTA_EXCEEDED`, ...) so a screen can branch on a specific case.
@immutable
sealed class AppException implements Exception {
  const AppException(this.message, {this.code, this.messageUr});

  final String message;
  final String? code;
  final String? messageUr;

  @override
  String toString() => '$runtimeType(${code ?? '-'}): $message';
}

/// The server could not be reached at all (no connection, DNS, refused).
final class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Cannot reach AgriMind. Check your internet connection and try again.',
  ]) : super(code: 'NETWORK');
}

final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([
    super.message = 'The server took too long to answer. Try again in a moment.',
  ]) : super(code: 'TIMEOUT');
}

/// 401: wrong credentials on login, or an expired / revoked session anywhere else.
final class UnauthorizedException extends AppException {
  const UnauthorizedException(
      [super.message = 'Your session ended. Please sign in again.', String? code, String? messageUr])
      : super(code: code ?? 'UNAUTHORIZED', messageUr: messageUr);
}

/// 403: signed in, but this account may not do this.
final class ForbiddenException extends AppException {
  const ForbiddenException([super.message = 'Your account cannot do this.', String? code, String? messageUr])
      : super(code: code ?? 'FORBIDDEN', messageUr: messageUr);
}

/// 400 / 409 / 422: the request itself was rejected (validation, conflict, business rule).
final class BadRequestException extends AppException {
  const BadRequestException(super.message, {super.code, super.messageUr, this.statusCode});
  final int? statusCode;
}

final class NotFoundException extends AppException {
  const NotFoundException([super.message = 'We could not find that.', String? code, String? messageUr])
      : super(code: code ?? 'NOT_FOUND', messageUr: messageUr);
}

/// 429: too many requests (`RATE_LIMITED`, with Retry-After) or too many sign-in attempts.
final class TooManyRequestsException extends AppException {
  const TooManyRequestsException(
      [super.message = 'Too many attempts. Wait a few minutes and try again.',
      String? code,
      String? messageUr,
      this.retryAfter])
      : super(code: code ?? 'RATE_LIMITED', messageUr: messageUr);

  /// How long the server asked the app to wait (`Retry-After`), when it said.
  final Duration? retryAfter;
}

/// 426 `APP_UPDATE_REQUIRED`: this build is older than the backend accepts (backend ADR-0024).
/// The app shows a blocking update screen until the farmer updates.
final class UpdateRequiredException extends AppException {
  const UpdateRequiredException({
    String message = 'This version of AgriMind is too old. Please update the app.',
    String? messageUr,
    this.minimumVersion,
    this.updateUrl,
  }) : super(message, code: 'APP_UPDATE_REQUIRED', messageUr: messageUr);

  final String? minimumVersion;
  final String? updateUrl;
}

/// 5xx.
final class ServerException extends AppException {
  const ServerException(
      [super.message = 'Something went wrong on our side. Try again in a moment.',
      this.statusCode,
      String? code,
      String? messageUr])
      : super(code: code ?? 'SERVER_ERROR', messageUr: messageUr);
  final int? statusCode;
}

/// TLS failure (bad certificate). Never silently retried over plain HTTP.
final class InsecureConnectionException extends AppException {
  const InsecureConnectionException([
    super.message = 'The connection is not secure, so AgriMind stopped it.',
  ]) : super(code: 'INSECURE_CONNECTION');
}

/// The user backed out (closed a sheet, cancelled a request). NOT shown as an error.
final class OperationCancelledException extends AppException {
  const OperationCancelledException() : super('Cancelled', code: 'CANCELLED');
}

/// A phone permission (location, notifications) was refused. [isPermanent]: the farmer chose
/// "Don't ask again", so only the system settings can turn it back on.
final class PermissionDeniedException extends AppException {
  const PermissionDeniedException(super.message, {required this.permissionLabel, this.isPermanent = false})
      : super(code: 'PERMISSION_DENIED');
  final String permissionLabel;
  final bool isPermanent;
}

final class UnknownException extends AppException {
  const UnknownException([super.message = 'We received an unexpected response.', this.cause]) : super(code: 'UNKNOWN');
  final Object? cause;
}
