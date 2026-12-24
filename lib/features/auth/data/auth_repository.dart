import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../../../core/platform/device_name.dart';
import '../../../core/session/token_store.dart';
import '../models/app_user.dart';
import '../models/device_session.dart';
import 'dto/user_dto.dart';
import 'mappers/user_mapper.dart';

/// Sign-in, sign-out, the current user, password changes and signed-in devices against the
/// AgriMind backend (ADR-0019). Persists the session in [TokenStore]; refreshing the access
/// token is the network layer's job (AuthTokenInterceptor).
class AuthRepository {
  AuthRepository(this._dio, this._tokens, this._deviceName);

  final Dio _dio;
  final TokenStore _tokens;
  final Future<String?> Function() _deviceName;

  /// The user saved with the last session, or null when signed out. Never hits the network,
  /// so the app opens instantly offline; the first request refreshes the access token.
  Future<AppUser?> restoreSession() async {
    final raw = await _tokens.restore();
    if (raw == null || !_tokens.isSignedIn) return null;
    try {
      return UserDto.fromJson(asJson(jsonDecode(raw))).toModel();
    } catch (_) {
      await _tokens.clear();
      return null;
    }
  }

  Future<Result<AppUser>> signIn({required String username, required String password}) async {
    final device = await _deviceName();
    final result = await guardRequest(() async {
      final res = await _dio.post<Object?>(
        '/auth/login',
        data: {
          'username': username.trim(),
          'password': password,
          // "mobile" returns the refresh token in the body ("web" would set a browser cookie).
          'client': 'mobile',
          if (device != null) 'device_name': device,
        },
      );
      return SessionDto.fromJson(asJson(res.data));
    });
    return switch (result) {
      Success(:final data) => await _persist(data),
      // Wrong username and wrong password get the same message: never reveal which accounts exist.
      Failure(error: UnauthorizedException(:final messageUr)) => Failure(
          UnauthorizedException('That username and password do not match.', 'INVALID_CREDENTIALS', messageUr),
        ),
      Failure(:final error) => Failure(error),
    };
  }

  /// Latest profile (name, role, wallet or language may have been changed by the department).
  Future<Result<AppUser>> fetchMe() => guardRequest(() async {
        final res = await _dio.get<Object?>('/auth/me');
        final json = asJson(res.data);
        final user = UserDto.fromJson(json);
        await _tokens.saveUser(jsonEncode(json));
        return user.toModel();
      });

  /// Changes `preferred_language` and/or quiet hours (`PATCH /auth/me`); returns the new profile.
  Future<Result<AppUser>> updateMe(Map<String, Object?> changes) => guardRequest(() async {
        final res = await _dio.patch<Object?>('/auth/me', data: changes);
        final json = asJson(res.data);
        await _tokens.saveUser(jsonEncode(json));
        return UserDto.fromJson(json).toModel();
      });

  /// The backend ends every other session and returns a fresh one for this phone.
  Future<Result<AppUser>> changePassword({required String current, required String next}) async {
    final result = await guardRequest(() async {
      final res = await _dio.post<Object?>(
        '/auth/password',
        data: {'current_password': current, 'new_password': next},
      );
      return SessionDto.fromJson(asJson(res.data));
    });
    return switch (result) {
      Success(:final data) => await _persist(data),
      // A wrong current password is a 400 with the backend's own message; a 401 here means the
      // session itself ended and is handled like any other ended session.
      Failure(:final error) => Failure(error),
    };
  }

  /// Ends the session on the backend (`POST /auth/logout`, which never fails), then forgets it
  /// here. Offline or not, the phone is signed out.
  Future<void> signOut() async {
    final refresh = _tokens.refreshToken;
    if (refresh != null) {
      await guardRequest(() => _dio.post<Object?>('/auth/logout', data: {'refresh_token': refresh}));
    }
    await _tokens.clear();
  }

  Future<Result<List<DeviceSession>>> sessions() => guardRequest(() async {
        final res = await _dio.get<Object?>('/auth/sessions');
        return [for (final s in asJson(res.data).objList('items')) DeviceSessionDto.fromJson(s).toModel()];
      });

  /// Signs out one device (a lost phone).
  Future<Result<void>> revokeSession(String sessionId) => guardRequest(() async {
        await _dio.delete<Object?>('/auth/sessions/$sessionId');
      });

  /// Signs out every other device; this one stays signed in. Returns how many were ended.
  Future<Result<int>> revokeOtherSessions() => guardRequest(() async {
        final res = await _dio.post<Object?>('/auth/sessions/revoke-others');
        return asJson(res.data).intOrNull('revoked') ?? 0;
      });

  Future<Result<AppUser>> _persist(SessionDto session) async {
    final refresh = session.refreshToken;
    if (refresh == null) {
      return const Failure(UnknownException('The server did not start a session for this phone.'));
    }
    await _tokens.saveSession(
      accessToken: session.token,
      expiresInSeconds: session.expiresIn,
      refreshToken: refresh,
      userJson: jsonEncode(session.userJson),
    );
    return Success(session.user.toModel());
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(dioProvider),
    ref.watch(tokenStoreProvider),
    () => ref.read(deviceNameProvider.future),
  ),
);
