import 'dart:io';

import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/network/api_error_mapper.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _bad(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(requestOptions: options, statusCode: status, data: body),
  );
}

Map<String, dynamic> _body(String code, String message, [String? ur]) => {
      'detail': message,
      'error': {'code': code, 'message': message, 'message_ur': ur},
    };

void main() {
  test('reads code, message and Urdu message from the backend error shape', () {
    final e = ApiErrorMapper.fromDio(_bad(404, _body('FIELD_NOT_FOUND', 'Field not found', 'Khet nahi mila')));
    expect(e, isA<NotFoundException>());
    expect(e.code, 'FIELD_NOT_FOUND');
    expect(e.message, 'Field not found');
    expect(e.messageUr, 'Khet nahi mila');
  });

  test('400, 409 and 422 are bad requests that keep their status', () {
    for (final s in [400, 409, 422]) {
      final e = ApiErrorMapper.fromDio(_bad(s, _body('INVALID_INPUT', 'Bad')));
      expect(e, isA<BadRequestException>());
      expect((e as BadRequestException).statusCode, s);
    }
  });

  test('status codes map to their exception types', () {
    expect(ApiErrorMapper.fromDio(_bad(401, null)), isA<UnauthorizedException>());
    expect(ApiErrorMapper.fromDio(_bad(403, null)), isA<ForbiddenException>());
    expect(ApiErrorMapper.fromDio(_bad(429, null)), isA<TooManyRequestsException>());
    expect(ApiErrorMapper.fromDio(_bad(503, null)), isA<ServerException>());
  });

  test('falls back to detail when there is no error object', () {
    final e = ApiErrorMapper.fromDio(_bad(400, {'detail': 'Plain detail'}));
    expect(e.message, 'Plain detail');
  });

  test('a non-JSON 500 body never leaks into the message', () {
    final e = ApiErrorMapper.fromDio(_bad(500, '<html>Traceback ...</html>'));
    expect(e, isA<ServerException>());
    expect(e.message, isNot(contains('Traceback')));
  });

  test('transport failures', () {
    final o = RequestOptions(path: '/x');
    expect(ApiErrorMapper.fromDio(DioException(requestOptions: o, type: DioExceptionType.connectionTimeout)),
        isA<RequestTimeoutException>());
    expect(ApiErrorMapper.fromDio(DioException(requestOptions: o, type: DioExceptionType.receiveTimeout)),
        isA<RequestTimeoutException>());
    expect(ApiErrorMapper.fromDio(DioException(requestOptions: o, type: DioExceptionType.connectionError)),
        isA<NetworkException>());
    expect(ApiErrorMapper.fromDio(DioException(requestOptions: o, type: DioExceptionType.badCertificate)),
        isA<InsecureConnectionException>());
    expect(ApiErrorMapper.fromDio(DioException(requestOptions: o, type: DioExceptionType.cancel)),
        isA<OperationCancelledException>());
    expect(
      ApiErrorMapper.fromDio(
          DioException(requestOptions: o, type: DioExceptionType.unknown, error: const SocketException('down'))),
      isA<NetworkException>(),
    );
  });
}
