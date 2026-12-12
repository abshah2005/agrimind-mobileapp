import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the backend session token: in memory for every request, persisted in the Android
/// Keystore (flutter_secure_storage) so the farmer stays signed in across launches.
///
/// It lives in core because the network layer needs it; *who* is signed in is the auth
/// feature's business. When the backend rejects the token, [unauthorized] fires and the auth
/// feature ends the session (the router then redirects to sign-in).
class TokenStore {
  TokenStore(this._storage);

  static const String _tokenKey = 'session_token';
  static const String _userKey = 'session_user';

  final FlutterSecureStorage _storage;
  final StreamController<void> _unauthorized = StreamController<void>.broadcast();
  String? _token;

  String? get token => _token;
  Stream<void> get unauthorized => _unauthorized.stream;

  /// Loads the saved token and user JSON. Returns null user JSON when nothing is saved or the
  /// keystore entry cannot be read (e.g. after a restore onto a new phone): sign in again.
  Future<String?> restore() async {
    try {
      _token = await _storage.read(key: _tokenKey);
      if (_token == null) return null;
      return await _storage.read(key: _userKey);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> save({required String token, required String userJson}) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: userJson);
  }

  Future<void> saveUser(String userJson) => _storage.write(key: _userKey, value: userJson);

  Future<void> clear() async {
    _token = null;
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);
    } catch (_) {
      // Nothing more to do: the in-memory token is gone, which is what requests use.
    }
  }

  /// Called by the network layer when a request that carried a token got 401.
  void reportUnauthorized() {
    if (_token == null) return;
    _unauthorized.add(null);
  }

  void dispose() => _unauthorized.close();
}

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

final tokenStoreProvider = Provider<TokenStore>((ref) {
  final store = TokenStore(ref.watch(secureStorageProvider));
  ref.onDispose(store.dispose);
  return store;
});
