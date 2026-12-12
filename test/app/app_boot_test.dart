import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('signed out: the sign-in screen shows', (tester) async {
    await pumpApp(tester, session: const Unauthenticated());
    expect(find.text('Sign in to AgriMind'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('a session that ended shows why on the sign-in screen', (tester) async {
    await pumpApp(tester, session: const Unauthenticated(reason: 'Your session ended. Please sign in again.'));
    expect(find.text('Your session ended. Please sign in again.'), findsOneWidget);
  });

  testWidgets('empty sign-in form shows validation messages', (tester) async {
    await pumpApp(tester, session: const Unauthenticated());
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your username'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('signed in: home and the five tabs show', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));
    expect(find.text('Your farm today'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final tab in ['Home', 'Irrigation', 'Pump', 'Prices', 'More']) {
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)), findsOneWidget);
    }
  });

  testWidgets('temporary password: only the change-password screen', (tester) async {
    const temp = AppUser(username: 'ali.raza', name: 'Ali Raza', role: UserRole.farmer, mustChangePassword: true);
    await pumpApp(tester, session: const Authenticated(temp));
    expect(find.text('Choose a new password'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('More shows the profile and signs out back to sign-in', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('0x7099…79C8'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to AgriMind'), findsOneWidget);
  });

  testWidgets('offline shows the banner without blocking', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer), online: false);
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(find.text('Your farm today'), findsOneWidget);
  });
}
