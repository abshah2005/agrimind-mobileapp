import 'package:agrimind/core/network/api_error_mapper.dart';
import 'package:agrimind/core/network/auth_token_interceptor.dart';
import 'package:agrimind/core/session/session_refresher.dart';
import 'package:agrimind/core/session/token_store.dart';
import 'package:agrimind/core/error/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

/// Wires the real store, refresher and interceptor to one scripted backend.
class Harness {
  Harness(Future<(int, Object?)> Function(RequestOptions o, Harness h) script, {DateTime? now}) {
    clock = now ?? DateTime.utc(2026, 12, 24, 10);
    store = TokenStore(const FlutterSecureStorage(), now: () => clock);
    backend = FakeBackend((o) => script(o, this));
    final session = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = backend;
    refresher = SessionRefresher(store, session);
    dio = Dio(BaseOptions(baseUrl: 'http://api'))
      ..httpClientAdapter = backend
      ..interceptors.add(AuthTokenInterceptor(store, refresher, session));
    store.unauthorized.listen((_) => signOuts++);
  }

  late DateTime clock;
  late final TokenStore store;
  late final FakeBackend backend;
  late final SessionRefresher refresher;
  late final Dio dio;
  int signOuts = 0;

  Future<void> signIn({int expiresIn = 900}) => store.saveSession(
        accessToken: 'access-1',
        expiresInSeconds: expiresIn,
        refreshToken: 'sid.secret-1',
        userJson: '{}',
      );

  String? authOf(int i) => backend.requests[i].headers['Authorization'] as String?;
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('a fresh token is sent as is; no refresh', () async {
    final h = Harness((o, h) async => (200, {'ok': true}));
    await h.signIn();
    await h.dio.get<Object?>('/fields');
    expect(h.backend.count('/auth/refresh'), 0);
    expect(h.authOf(0), 'Bearer access-1');
  });

  test('a token about to expire is refreshed before the request, and the refresh token rotates', () async {
    final h = Harness((o, h) async {
      if (o.path == '/auth/refresh') {
        expect((o.data as Map<String, dynamic>)['refresh_token'], 'sid.secret-1');
        return (200, sessionJson(token: 'access-2', refresh: 'sid.secret-2'));
      }
      return (200, {'ok': true});
    });
    await h.signIn(expiresIn: 30); // inside the 60 s margin
    await h.dio.get<Object?>('/fields');
    expect(h.backend.requests.map((r) => r.path), ['/auth/refresh', '/fields']);
    expect(h.authOf(1), 'Bearer access-2');
    expect(h.store.refreshToken, 'sid.secret-2');
  });

  test('a refresh answered without refresh_token (grace window) keeps the stored one', () async {
    final h = Harness((o, h) async =>
        o.path == '/auth/refresh' ? (200, sessionJson(token: 'access-2', refresh: null)) : (200, {'ok': true}));
    await h.signIn(expiresIn: 0);
    await h.dio.get<Object?>('/fields');
    expect(h.store.accessToken, 'access-2');
    expect(h.store.refreshToken, 'sid.secret-1');
  });

  test('ACCESS_TOKEN_EXPIRED: refresh, then retry the request once', () async {
    final h = Harness((o, h) async {
      if (o.path == '/auth/refresh') return (200, sessionJson(token: 'access-2', refresh: 'sid.secret-2'));
      final auth = o.headers['Authorization'];
      return auth == 'Bearer access-2' ? (200, {'ok': true}) : (401, errorJson('ACCESS_TOKEN_EXPIRED'));
    });
    await h.signIn();
    final res = await h.dio.get<Object?>('/fields');
    expect(res.statusCode, 200);
    expect(h.backend.requests.map((r) => r.path), ['/fields', '/auth/refresh', '/fields']);
    expect(h.signOuts, 0);
  });

  test('the retry is not retried again', () async {
    final h = Harness((o, h) async =>
        o.path == '/auth/refresh' ? (200, sessionJson(token: 'access-2')) : (401, errorJson('ACCESS_TOKEN_EXPIRED')));
    await h.signIn();
    await expectLater(h.dio.get<Object?>('/fields'), throwsA(isA<DioException>()));
    expect(h.backend.count('/auth/refresh'), 1);
    expect(h.backend.count('/fields'), 2);
  });

  test('concurrent requests share one refresh (a second would look like token theft)', () async {
    final h = Harness((o, h) async {
      if (o.path == '/auth/refresh') {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return (200, sessionJson(token: 'access-2', refresh: 'sid.secret-2'));
      }
      return (200, {'ok': true});
    });
    await h.signIn(expiresIn: 0);
    await Future.wait([for (var i = 0; i < 5; i++) h.dio.get<Object?>('/fields/$i')]);
    expect(h.backend.count('/auth/refresh'), 1);
    expect(
        h.backend.requests
            .where((r) => r.path != '/auth/refresh')
            .every((r) => r.headers['Authorization'] == 'Bearer access-2'),
        isTrue);
  });

  test('SESSION_EXPIRED signs out', () async {
    final h = Harness((o, h) async => (401, errorJson('SESSION_EXPIRED')));
    await h.signIn();
    await expectLater(h.dio.get<Object?>('/fields'), throwsA(isA<DioException>()));
    await Future<void>.delayed(Duration.zero);
    expect(h.signOuts, 1);
  });

  test('a refused refresh signs out', () async {
    final h = Harness((o, h) async =>
        o.path == '/auth/refresh' ? (401, errorJson('SESSION_EXPIRED')) : (401, errorJson('ACCESS_TOKEN_EXPIRED')));
    await h.signIn(expiresIn: 0);
    await expectLater(h.dio.get<Object?>('/fields'), throwsA(isA<DioException>()));
    await Future<void>.delayed(Duration.zero);
    expect(h.signOuts, greaterThanOrEqualTo(1));
  });

  test('offline during a refresh is not a sign-out', () async {
    final h = Harness((o, h) async => throw DioException(requestOptions: o, type: DioExceptionType.connectionError));
    await h.signIn(expiresIn: 0);
    Object? error;
    try {
      await h.dio.get<Object?>('/fields');
    } catch (e) {
      error = e;
    }
    expect(ApiErrorMapper.fromDio(error! as DioException), isA<NetworkException>());
    await Future<void>.delayed(Duration.zero);
    expect(h.signOuts, 0);
    expect(h.store.isSignedIn, isTrue);
  });

  test('login, refresh and logout never trigger a refresh', () async {
    final h = Harness((o, h) async => (200, {'ok': true}));
    await h.signIn(expiresIn: 0);
    await h.dio.post<Object?>('/auth/logout', data: {'refresh_token': 'sid.secret-1'});
    await h.dio.post<Object?>('/auth/login', data: {});
    expect(h.backend.count('/auth/refresh'), 0);
    // Logout still carries the (expired) access token when there is one.
    expect(h.authOf(0), 'Bearer access-1');
  });

  test('restore: a build from before refresh tokens is signed out; a saved session comes back', () async {
    FlutterSecureStorage.setMockInitialValues({'session_token': 'old-8h-token', 'session_user': '{}'});
    final old = TokenStore(const FlutterSecureStorage());
    expect(await old.restore(), isNull);
    expect(old.isSignedIn, isFalse);

    FlutterSecureStorage.setMockInitialValues({'session_refresh_token': 'sid.s', 'session_user': '{"username":"a"}'});
    final saved = TokenStore(const FlutterSecureStorage());
    expect(await saved.restore(), '{"username":"a"}');
    expect(saved.isSignedIn, isTrue);
    expect(saved.needsRefresh, isTrue);
  });
}
