import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../../../core/session/token_store.dart';
import '../models/app_user.dart';
import 'dto/user_dto.dart';
import 'mappers/user_mapper.dart';

/// Sign-in, the current user and password changes against the AgriMind backend
/// (`/auth/login`, `/auth/me`, `/auth/password`). Persists the session in [TokenStore].
class AuthRepository {
  AuthRepository(this._dio, this._tokens);

  final Dio _dio;
  final TokenStore _tokens;

  /// The user saved with the last session, or null when signed out. Never hits the network,
  /// so the app opens instantly offline.
  Future<AppUser?> restoreSession() async {
    final raw = await _tokens.restore();
    if (raw == null || _tokens.token == null) return null;
    try {
      return UserDto.fromJson(asJson(jsonDecode(raw))).toModel();
    } catch (_) {
      await _tokens.clear();
      return null;
    }
  }

  Future<Result<AppUser>> signIn({required String username, required String password}) async {
    final result = await guardRequest(() async {
      final res = await _dio.post<Object?>(
        '/auth/login',
        data: {'username': username.trim(), 'password': password},
      );
      return SessionDto.fromJson(asJson(res.data));
    });
    return switch (result) {
      Success(:final data) => Success(await _persist(data)),
      // Wrong username and wrong password get the same message: never reveal which accounts exist.
      Failure(error: UnauthorizedException(:final messageUr)) => Failure(
          UnauthorizedException('That username and password do not match.', 'INVALID_CREDENTIALS', messageUr),
        ),
      Failure(:final error) => Failure(error),
    };
  }

  /// Latest profile (name or role may have been changed by the department).
  Future<Result<AppUser>> fetchMe() => guardRequest(() async {
        final res = await _dio.get<Object?>('/auth/me');
        final user = UserDto.fromJson(asJson(res.data));
        await _tokens.saveUser(jsonEncode(user.toJson()));
        return user.toModel();
      });

  /// The backend signs out every other session and returns a fresh token.
  Future<Result<AppUser>> changePassword({required String current, required String next}) async {
    final result = await guardRequest(() async {
      final res = await _dio.post<Object?>(
        '/auth/password',
        data: {'current_password': current, 'new_password': next},
      );
      return SessionDto.fromJson(asJson(res.data));
    });
    return switch (result) {
      Success(:final data) => Success(await _persist(data)),
      // A wrong current password is a 400 with the backend's own message; a 401 here means the
      // session itself ended and is handled like any other expired session.
      Failure(:final error) => Failure(error),
    };
  }

  Future<void> signOut() => _tokens.clear();

  Future<AppUser> _persist(SessionDto session) async {
    await _tokens.save(token: session.token, userJson: jsonEncode(session.user.toJson()));
    return session.user.toModel();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider), ref.watch(tokenStoreProvider)),
);
