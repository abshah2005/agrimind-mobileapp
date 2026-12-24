import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The backend session on this phone (backend ADR-0019, mobile note 0001):
///
/// - a **refresh token** (`<session id>.<secret>`), rotated on every refresh, kept in the
///   Android Keystore (flutter_secure_storage) so the farmer stays signed in across launches;
/// - a short-lived **access token** (15 minutes) and its expiry, kept in memory only. After a
///   restart the first request refreshes it.
///
/// It lives in core because the network layer needs it; *who* is signed in is the auth
/// feature's business. When the session ends on the backend, [unauthorized] fires and the auth
/// feature signs out (the router then redirects to sign-in).
class TokenStore {
  TokenStore(this._storage, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const String _refreshKey = 'session_refresh_token';
  static const String _userKey = 'session_user';

  /// Pre-ADR-0019 builds stored an 8-hour token here. The backend rejects it, so it is deleted.
  static const String _legacyTokenKey = 'session_token';

  /// Renew the access token this long before it expires, so a request never leaves with a
  /// token that dies on the way.
  static const Duration refreshMargin = Duration(seconds: 60);

  final FlutterSecureStorage _storage;
  final DateTime Function() _now;
  final StreamController<void> _unauthorized = StreamController<void>.broadcast();

  String? _accessToken;
  DateTime? _accessExpiresAt;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  /// A session exists on this phone (it may still need a fresh access token).
  bool get isSignedIn => _refreshToken != null;

  /// The access token is missing or expires within [refreshMargin].
  bool get needsRefresh {
    final exp = _accessExpiresAt;
    return _accessToken == null || exp == null || !_now().add(refreshMargin).isBefore(exp);
  }

  Stream<void> get unauthorized => _unauthorized.stream;

  /// Loads the saved refresh token and user JSON. Returns the user JSON when both are there,
  /// else null (sign in again): nothing saved, a build from before refresh tokens, or a
  /// keystore entry that cannot be read (for example after a restore onto a new phone).
  Future<String?> restore() async {
    try {
      await _storage.delete(key: _legacyTokenKey);
      _refreshToken = await _storage.read(key: _refreshKey);
      if (_refreshToken == null) return null;
      final user = await _storage.read(key: _userKey);
      if (user == null) await clear();
      return user;
    } catch (_) {
      await clear();
      return null;
    }
  }

  /// A new session (sign-in, password change): both tokens and the user.
  Future<void> saveSession({
    required String accessToken,
    required int expiresInSeconds,
    required String refreshToken,
    required String userJson,
  }) async {
    _setAccess(accessToken, expiresInSeconds);
    _refreshToken = refreshToken;
    await _storage.write(key: _refreshKey, value: refreshToken);
    await _storage.write(key: _userKey, value: userJson);
  }

  /// After `POST /auth/refresh`. [refreshToken] is null when the backend accepted a token that
  /// was just replaced (two refreshes at once): keep the stored one.
  Future<void> saveRefresh({
    required String accessToken,
    required int expiresInSeconds,
    String? refreshToken,
    String? userJson,
  }) async {
    _setAccess(accessToken, expiresInSeconds);
    if (refreshToken != null) {
      _refreshToken = refreshToken;
      await _storage.write(key: _refreshKey, value: refreshToken);
    }
    if (userJson != null) await _storage.write(key: _userKey, value: userJson);
  }

  Future<void> saveUser(String userJson) => _storage.write(key: _userKey, value: userJson);

  Future<void> clear() async {
    _accessToken = null;
    _accessExpiresAt = null;
    _refreshToken = null;
    try {
      await _storage.delete(key: _refreshKey);
      await _storage.delete(key: _userKey);
    } catch (_) {
      // Nothing more to do: the in-memory tokens are gone, which is what requests use.
    }
  }

  /// The session is over on the backend (`SESSION_EXPIRED`, or a refresh refused).
  void reportUnauthorized() {
    if (!isSignedIn) return;
    _unauthorized.add(null);
  }

  void _setAccess(String token, int expiresInSeconds) {
    _accessToken = token;
    _accessExpiresAt = _now().add(Duration(seconds: expiresInSeconds));
  }

  void dispose() => _unauthorized.close();
}

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

final tokenStoreProvider = Provider<TokenStore>((ref) {
  final store = TokenStore(ref.watch(secureStorageProvider));
  ref.onDispose(store.dispose);
  return store;
});
