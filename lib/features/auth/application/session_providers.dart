import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../../../core/session/token_store.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';
import 'session_state.dart';

/// App-wide session. Firebase is not used for auth: the AgriMind backend issues an 8-hour
/// bearer token with no refresh endpoint, so the session is:
///
/// 1. restored from secure storage on launch (instant, works offline),
/// 2. confirmed in the background with GET /auth/me (picks up profile changes),
/// 3. ended when any request carrying the token gets 401 (TokenStore.unauthorized).
///
/// ViewModels call [signIn] / [signOut]; the router redirects on the state change.
/// ViewModels never navigate after auth.
class SessionController extends AsyncNotifier<SessionState> {
  StreamSubscription<void>? _unauthorizedSub;

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<SessionState> build() async {
    _unauthorizedSub?.cancel();
    _unauthorizedSub = ref.watch(tokenStoreProvider).unauthorized.listen(
          (_) => _end('Your session ended. Please sign in again.'),
        );
    ref.onDispose(() => _unauthorizedSub?.cancel());

    final user = await _repo.restoreSession();
    if (user == null) return const Unauthenticated();
    unawaited(_refreshProfile());
    return Authenticated(user);
  }

  Future<Result<AppUser>> signIn({required String username, required String password}) async {
    final result = await _repo.signIn(username: username, password: password);
    if (result case Success(:final data)) {
      if (ref.mounted) state = AsyncData(Authenticated(data));
    }
    return result;
  }

  Future<Result<AppUser>> changePassword({required String current, required String next}) async {
    final result = await _repo.changePassword(current: current, next: next);
    if (result case Success(:final data)) {
      if (ref.mounted) state = AsyncData(Authenticated(data));
    }
    return result;
  }

  Future<void> signOut() => _end(null);

  Future<void> _end(String? reason) async {
    await _repo.signOut();
    if (ref.mounted) state = AsyncData(Unauthenticated(reason: reason));
  }

  /// Offline or server errors keep the restored session; only a 401 (handled by the
  /// unauthorized stream) ends it.
  Future<void> _refreshProfile() async {
    final result = await _repo.fetchMe();
    if (!ref.mounted) return;
    if (result case Success(:final data)) {
      if (state.value is Authenticated && (state.value! as Authenticated).user != data) {
        state = AsyncData(Authenticated(data));
      }
    } else if (result case Failure(error: UnauthorizedException())) {
      await _end('Your session ended. Please sign in again.');
    }
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, SessionState>(SessionController.new);

/// The signed-in user, or null. Data providers key off this.
final currentUserProvider = Provider<AppUser?>((ref) {
  final session = ref.watch(sessionProvider).value;
  return session is Authenticated ? session.user : null;
});
