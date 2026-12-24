import 'dart:convert';

import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/error/result.dart';
import 'package:agrimind/core/session/token_store.dart';
import 'package:agrimind/features/auth/data/auth_repository.dart';
import 'package:agrimind/features/auth/models/app_user.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

void main() {
  late TokenStore tokens;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokens = TokenStore(const FlutterSecureStorage());
  });

  (AuthRepository, FakeBackend) repoWith(Future<(int, Object?)> Function(RequestOptions o) script, {String? device}) {
    final backend = FakeBackend(script);
    final dio = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = backend;
    return (AuthRepository(dio, tokens, () async => device), backend);
  }

  group('signIn', () {
    test('asks for a mobile session naming the phone, and stores both tokens', () async {
      final (repo, backend) = repoWith((o) async => (200, sessionJson()), device: 'Samsung SM-A145F');

      final result = await repo.signIn(username: ' ali.raza ', password: 'demo1234');

      final user = (result as Success<AppUser>).data;
      expect(user.name, 'Ali Raza');
      expect(user.shortAddress, '0x7099…79C8');
      final sent = backend.requests.single.data as Map<String, dynamic>;
      expect(sent,
          {'username': 'ali.raza', 'password': 'demo1234', 'client': 'mobile', 'device_name': 'Samsung SM-A145F'});
      expect(tokens.accessToken, 'access-1');
      expect(tokens.refreshToken, 'sid.secret-1');
      expect(tokens.needsRefresh, isFalse);
    });

    test('no device name: the field is left out', () async {
      final (repo, backend) = repoWith((o) async => (200, sessionJson()));
      await repo.signIn(username: 'a', password: 'b');
      expect((backend.requests.single.data as Map<String, dynamic>).containsKey('device_name'), isFalse);
    });

    test('wrong credentials never reveal whether the account exists', () async {
      final (repo, _) = repoWith((o) async => (401, errorJson('INVALID_CREDENTIALS', 'Unknown user ali.razaa')));
      final result = await repo.signIn(username: 'ali.razaa', password: 'x');
      final error = (result as Failure<AppUser>).error;
      expect(error, isA<UnauthorizedException>());
      expect(error.message, 'That username and password do not match.');
      expect(tokens.isSignedIn, isFalse);
    });

    test('a locked account shows the backend wait message', () async {
      final (repo, _) = repoWith((o) async => (429, errorJson('TOO_MANY_REQUESTS', 'Too many attempts.')));
      final result = await repo.signIn(username: 'a', password: 'b');
      expect((result as Failure<AppUser>).error, isA<TooManyRequestsException>());
    });

    test('offline is a network failure, not a crash', () async {
      final (repo, _) =
          repoWith((o) async => throw DioException(requestOptions: o, type: DioExceptionType.connectionError));
      final result = await repo.signIn(username: 'a', password: 'b');
      expect((result as Failure<AppUser>).error, isA<NetworkException>());
    });

    test('a session without a refresh token is refused (a web session by mistake)', () async {
      final (repo, _) = repoWith((o) async => (200, sessionJson(refresh: null)));
      final result = await repo.signIn(username: 'a', password: 'b');
      expect(result, isA<Failure<AppUser>>());
      expect(tokens.isSignedIn, isFalse);
    });
  });

  group('changePassword', () {
    test('a wrong current password keeps the backend message', () async {
      final (repo, _) =
          repoWith((o) async => (400, errorJson('INVALID_CREDENTIALS', 'The current password is wrong.')));
      final result = await repo.changePassword(current: 'x', next: 'abcdefgh');
      final error = (result as Failure<AppUser>).error;
      expect(error, isA<BadRequestException>());
      expect(error.message, 'The current password is wrong.');
    });

    test('success stores the new session for this phone', () async {
      final (repo, _) = repoWith((o) async => (200, sessionJson(token: 'access-9', refresh: 'sid.secret-9')));
      final result = await repo.changePassword(current: 'x', next: 'abcdefgh');
      expect(result.isSuccess, isTrue);
      expect(tokens.refreshToken, 'sid.secret-9');
    });
  });

  group('signOut', () {
    test('ends the session on the backend, then forgets it', () async {
      final (repo, backend) = repoWith((o) async => (200, {'ok': true}));
      await tokens.saveSession(accessToken: 'a', expiresInSeconds: 900, refreshToken: 'sid.s', userJson: '{}');
      await repo.signOut();
      expect(backend.requests.single.path, '/auth/logout');
      expect((backend.requests.single.data as Map<String, dynamic>)['refresh_token'], 'sid.s');
      expect(tokens.isSignedIn, isFalse);
    });

    test('offline still signs out on the phone', () async {
      final (repo, _) =
          repoWith((o) async => throw DioException(requestOptions: o, type: DioExceptionType.connectionError));
      await tokens.saveSession(accessToken: 'a', expiresInSeconds: 900, refreshToken: 'sid.s', userJson: '{}');
      await repo.signOut();
      expect(tokens.isSignedIn, isFalse);
    });
  });

  group('restoreSession', () {
    test('returns null when nothing is saved', () async {
      final (repo, _) = repoWith((o) async => (200, {}));
      expect(await repo.restoreSession(), isNull);
    });

    test('comes back from storage without a request', () async {
      FlutterSecureStorage.setMockInitialValues({
        'session_refresh_token': 'sid.s',
        'session_user': jsonEncode(sessionJson()['user']),
      });
      tokens = TokenStore(const FlutterSecureStorage());
      final (repo, backend) = repoWith((o) async => (200, {}));
      final user = await repo.restoreSession();
      expect(user?.username, 'ali.raza');
      expect(backend.requests, isEmpty);
    });

    test('clears a corrupt saved user', () async {
      FlutterSecureStorage.setMockInitialValues({'session_refresh_token': 'sid.s', 'session_user': 'not json'});
      tokens = TokenStore(const FlutterSecureStorage());
      final (repo, _) = repoWith((o) async => (200, {}));
      expect(await repo.restoreSession(), isNull);
      expect(tokens.isSignedIn, isFalse);
    });
  });

  test('signed-in devices', () async {
    final (repo, _) = repoWith((o) async => (
          200,
          {
            'count': 2,
            'items': [
              {
                'session_id': 'a',
                'client': 'mobile',
                'device_name': 'Samsung SM-A145F',
                'user_agent': null,
                'ip': '1.2.3.4',
                'created_at': '2026-12-20T10:00:00Z',
                'last_used_at': '2026-12-24T09:00:00Z',
                'expires_at': '2027-01-20T10:00:00Z',
                'current': true,
                'push': true,
              },
              {
                'session_id': 'b',
                'client': 'web',
                'device_name': null,
                'user_agent': 'Mozilla',
                'ip': null,
                'created_at': '2026-12-20T10:00:00Z',
                'last_used_at': '2026-12-21T09:00:00Z',
                'expires_at': '2027-01-20T10:00:00Z',
                'current': false,
              },
            ],
          }
        ));
    final list = (await repo.sessions()).dataOrNull!;
    expect(list.first.isCurrent, isTrue);
    expect(list.first.receivesPush, isTrue);
    expect(list.last.label, 'Web browser');
  });

  group('AppUser', () {
    test('initials', () {
      const u = AppUser(username: 'f', name: 'Fatima Bibi', role: UserRole.farmer, mustChangePassword: false);
      expect(u.initials, 'FB');
    });
  });
}
