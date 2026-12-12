import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/error/result.dart';
import 'package:agrimind/core/session/token_store.dart';
import 'package:agrimind/features/auth/data/auth_repository.dart';
import 'package:agrimind/features/auth/models/app_user.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _MockTokenStore extends Mock implements TokenStore {}

Response<Object?> _ok(String path, Object? data) =>
    Response<Object?>(requestOptions: RequestOptions(path: path), statusCode: 200, data: data);

DioException _error(String path, int status, Map<String, dynamic> body) {
  final o = RequestOptions(path: path);
  return DioException(
    requestOptions: o,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(requestOptions: o, statusCode: status, data: body),
  );
}

const _sessionJson = {
  'token': 'tok-123',
  'token_type': 'bearer',
  'expires_in': 28800,
  'user': {
    'username': 'ali.raza',
    'name': 'Ali Raza',
    'role': 'farmer',
    'farmer_address': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
    'must_change_password': false,
  },
};

void main() {
  late _MockDio dio;
  late _MockTokenStore tokens;
  late AuthRepository repo;

  setUp(() {
    dio = _MockDio();
    tokens = _MockTokenStore();
    repo = AuthRepository(dio, tokens);
    when(() => tokens.save(token: any(named: 'token'), userJson: any(named: 'userJson'))).thenAnswer((_) async {});
    when(() => tokens.clear()).thenAnswer((_) async {});
  });

  group('signIn', () {
    test('saves the token and returns the user', () async {
      when(() => dio.post<Object?>('/auth/login', data: any(named: 'data')))
          .thenAnswer((_) async => _ok('/auth/login', _sessionJson));

      final result = await repo.signIn(username: ' ali.raza ', password: 'demo1234');

      final user = (result as Success<AppUser>).data;
      expect(user.name, 'Ali Raza');
      expect(user.role, UserRole.farmer);
      expect(user.shortAddress, '0x7099…79C8');
      verify(() => tokens.save(token: 'tok-123', userJson: any(named: 'userJson'))).called(1);
      // The username is trimmed before it is sent.
      final sent = verify(() => dio.post<Object?>('/auth/login', data: captureAny(named: 'data'))).captured.single;
      expect((sent as Map<String, dynamic>)['username'], 'ali.raza');
    });

    test('wrong credentials never reveal whether the account exists', () async {
      when(() => dio.post<Object?>('/auth/login', data: any(named: 'data'))).thenThrow(
        _error('/auth/login', 401, {
          'detail': 'Unknown user ali.razaa',
          'error': {'code': 'INVALID_CREDENTIALS', 'message': 'Unknown user ali.razaa'},
        }),
      );

      final result = await repo.signIn(username: 'ali.razaa', password: 'x');

      final error = (result as Failure<AppUser>).error;
      expect(error, isA<UnauthorizedException>());
      expect(error.message, 'That username and password do not match.');
      expect(error.message, isNot(contains('ali.razaa')));
      verifyNever(() => tokens.save(token: any(named: 'token'), userJson: any(named: 'userJson')));
    });

    test('a locked account shows the backend wait message', () async {
      when(() => dio.post<Object?>('/auth/login', data: any(named: 'data'))).thenThrow(
        _error('/auth/login', 429, {
          'detail': 'Too many attempts. Try again in 15 minutes.',
          'error': {'code': 'TOO_MANY_REQUESTS', 'message': 'Too many attempts. Try again in 15 minutes.'},
        }),
      );
      final result = await repo.signIn(username: 'a', password: 'b');
      expect((result as Failure<AppUser>).error, isA<TooManyRequestsException>());
    });

    test('offline is a network failure, not a crash', () async {
      when(() => dio.post<Object?>('/auth/login', data: any(named: 'data'))).thenThrow(
        DioException(requestOptions: RequestOptions(path: '/auth/login'), type: DioExceptionType.connectionError),
      );
      final result = await repo.signIn(username: 'a', password: 'b');
      expect((result as Failure<AppUser>).error, isA<NetworkException>());
    });

    test('a malformed response is an unknown failure', () async {
      when(() => dio.post<Object?>('/auth/login', data: any(named: 'data')))
          .thenAnswer((_) async => _ok('/auth/login', {'token': 42}));
      final result = await repo.signIn(username: 'a', password: 'b');
      expect((result as Failure<AppUser>).error, isA<UnknownException>());
    });
  });

  group('changePassword', () {
    test('a wrong current password keeps the backend message', () async {
      when(() => dio.post<Object?>('/auth/password', data: any(named: 'data'))).thenThrow(
        _error('/auth/password', 400, {
          'detail': 'The current password is wrong.',
          'error': {'code': 'INVALID_CREDENTIALS', 'message': 'The current password is wrong.'},
        }),
      );
      final result = await repo.changePassword(current: 'x', next: 'abcdefgh');
      final error = (result as Failure<AppUser>).error;
      expect(error, isA<BadRequestException>());
      expect(error.message, 'The current password is wrong.');
    });

    test('success stores the new token', () async {
      when(() => dio.post<Object?>('/auth/password', data: any(named: 'data')))
          .thenAnswer((_) async => _ok('/auth/password', _sessionJson));
      final result = await repo.changePassword(current: 'x', next: 'abcdefgh');
      expect(result.isSuccess, isTrue);
      verify(() => tokens.save(token: 'tok-123', userJson: any(named: 'userJson'))).called(1);
    });
  });

  group('restoreSession', () {
    test('returns null when nothing is saved', () async {
      when(() => tokens.restore()).thenAnswer((_) async => null);
      when(() => tokens.token).thenReturn(null);
      expect(await repo.restoreSession(), isNull);
    });

    test('clears a corrupt saved user', () async {
      when(() => tokens.restore()).thenAnswer((_) async => 'not json');
      when(() => tokens.token).thenReturn('tok');
      expect(await repo.restoreSession(), isNull);
      verify(() => tokens.clear()).called(1);
    });
  });

  group('AppUser', () {
    test('initials', () {
      const u = AppUser(username: 'f', name: 'Fatima Bibi', role: UserRole.farmer, mustChangePassword: false);
      expect(u.initials, 'FB');
      const single = AppUser(username: 'f', name: 'Fatima', role: UserRole.farmer, mustChangePassword: false);
      expect(single.initials, 'F');
    });
  });
}
