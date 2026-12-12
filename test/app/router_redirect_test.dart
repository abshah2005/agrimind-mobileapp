import 'package:agrimind/app/router/app_router.dart';
import 'package:agrimind/features/auth/auth.dart';
import 'package:agrimind/features/home/home.dart';
import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:agrimind/features/more/more.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _farmer = AppUser(username: 'ali.raza', name: 'Ali Raza', role: UserRole.farmer, mustChangePassword: false);
const _temporary = AppUser(username: 'ali.raza', name: 'Ali Raza', role: UserRole.farmer, mustChangePassword: true);

String? go(AsyncValue<SessionState> session, String location) => redirectFor(session: session, location: location);

void main() {
  const loading = AsyncLoading<SessionState>();
  const signedOut = AsyncData<SessionState>(Unauthenticated());
  const signedOutWithReason = AsyncData<SessionState>(Unauthenticated(reason: 'Your session ended.'));
  const signedIn = AsyncData<SessionState>(Authenticated(_farmer));
  const mustChange = AsyncData<SessionState>(Authenticated(_temporary));
  final failed = AsyncError<SessionState>(Exception('keystore'), StackTrace.empty);

  const appRoutes = [HomeRoutes.root, IrrigationRoutes.root, MoreRoutes.root, MoreRoutes.password, '/nowhere'];

  group('while the session is restoring', () {
    test('stays on splash', () => expect(go(loading, AuthRoutes.splash), isNull));
    for (final r in [...appRoutes, AuthRoutes.login, AuthRoutes.changePassword]) {
      test('$r → splash', () => expect(go(loading, r), AuthRoutes.splash));
    }
  });

  group('signed out', () {
    test('may see sign-in', () => expect(go(signedOut, AuthRoutes.login), isNull));
    test('may see sign-in with a reason', () => expect(go(signedOutWithReason, AuthRoutes.login), isNull));
    test('splash → sign-in', () => expect(go(signedOut, AuthRoutes.splash), AuthRoutes.login));
    test('forced change-password → sign-in', () => expect(go(signedOut, AuthRoutes.changePassword), AuthRoutes.login));
    for (final r in appRoutes) {
      test('$r → sign-in', () => expect(go(signedOut, r), AuthRoutes.login));
    }
  });

  group('restore failed', () {
    test('treated as signed out', () => expect(go(failed, HomeRoutes.root), AuthRoutes.login));
    test('may see sign-in', () => expect(go(failed, AuthRoutes.login), isNull));
    test('splash → sign-in', () => expect(go(failed, AuthRoutes.splash), AuthRoutes.login));
  });

  group('signed in with a temporary password', () {
    test('stays on change-password', () => expect(go(mustChange, AuthRoutes.changePassword), isNull));
    for (final r in [...appRoutes, AuthRoutes.login, AuthRoutes.splash]) {
      test('$r → change-password', () => expect(go(mustChange, r), AuthRoutes.changePassword));
    }
  });

  group('signed in', () {
    test('splash → home', () => expect(go(signedIn, AuthRoutes.splash), HomeRoutes.root));
    test('sign-in → home', () => expect(go(signedIn, AuthRoutes.login), HomeRoutes.root));
    test('forced change-password → home', () => expect(go(signedIn, AuthRoutes.changePassword), HomeRoutes.root));
    for (final r in appRoutes) {
      test('$r stays', () => expect(go(signedIn, r), isNull));
    }
  });
}
