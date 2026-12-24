import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/network/api_error_mapper.dart';
import 'package:agrimind/core/network/app_headers_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

void main() {
  group('error mapping', () {
    test('426: update required, with the minimum and the link', () {
      final e = ApiErrorMapper.fromResponse(426, {
        'detail': 'too old',
        'error': {
          'code': 'APP_UPDATE_REQUIRED',
          'message': 'This version of the app (0.1.0) is too old.',
          'message_ur': 'App purani ho gayi hai. Barah-e-karam app update karein.',
          'details': {'platform': 'android', 'minimum': '0.3.0', 'update_url': 'https://example.org/agrimind.apk'},
        },
      });
      expect(e, isA<UpdateRequiredException>());
      final u = e as UpdateRequiredException;
      expect(u.minimumVersion, '0.3.0');
      expect(u.updateUrl, 'https://example.org/agrimind.apk');
      expect(u.messageUr, startsWith('App purani'));
    });

    test('429 RATE_LIMITED: a calm wait using Retry-After', () {
      Headers wait(String s) => Headers.fromMap({
            'retry-after': [s],
          });
      final body = errorJson('RATE_LIMITED', 'Too many requests. Try again in 20 seconds.');
      final short = ApiErrorMapper.fromResponse(429, body, headers: wait('3')) as TooManyRequestsException;
      expect(short.message, 'Please wait a moment and try again.');
      expect(short.retryAfter, const Duration(seconds: 3));
      expect(
          ApiErrorMapper.fromResponse(429, body, headers: wait('20')).message, 'Please wait 20 seconds and try again.');
      expect(
          ApiErrorMapper.fromResponse(429, body, headers: wait('90')).message, 'Please wait 2 minutes and try again.');
    });

    test('429 on sign-in keeps the backend lockout message', () {
      final e = ApiErrorMapper.fromResponse(429, errorJson('TOO_MANY_ATTEMPTS', 'Try again in 15 minutes.'));
      expect(e.message, 'Try again in 15 minutes.');
    });

    test('413: a generic, safe message', () {
      final e = ApiErrorMapper.fromResponse(
          413, errorJson('REQUEST_TOO_LARGE', 'The request body is larger than 1,048,576 bytes.'));
      expect(e, isA<BadRequestException>());
      expect(e.message, 'That was too much to send at once. Try again with less.');
    });
  });

  test('every request says which app build sends it; 426 opens the update gate', () async {
    UpdateRequiredException? gate;
    final backend = FakeBackend((o) async => o.path == '/old'
        ? (
            426,
            {
              'detail': 'too old',
              'error': {
                'code': 'APP_UPDATE_REQUIRED',
                'message': 'too old',
                'details': {'minimum': '9.0.0'},
              },
            }
          )
        : (200, {'ok': true}));
    final dio = Dio(BaseOptions(baseUrl: 'http://api'))
      ..httpClientAdapter = backend
      ..interceptors.add(AppHeadersInterceptor(version: '0.2.0+17', onUpdateRequired: (e) => gate = e));

    await dio.get<Object?>('/fields');
    expect(backend.requests.single.headers['X-App-Platform'], 'android');
    expect(backend.requests.single.headers['X-App-Version'], '0.2.0+17');
    expect(gate, isNull);

    await expectLater(dio.get<Object?>('/old'), throwsA(isA<DioException>()));
    expect(gate?.minimumVersion, '9.0.0');
  });
}
