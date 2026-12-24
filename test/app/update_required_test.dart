import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/network/app_update_gate.dart';
import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('a 426 replaces the whole app with the update screen', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));
    expect(find.text('Your farm today'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    container.read(appUpdateGateProvider.notifier).require(const UpdateRequiredException(minimumVersion: '0.3.0'));
    await tester.pumpAndSettle();

    expect(find.text('Update AgriMind'), findsOneWidget);
    expect(find.textContaining('0.3.0 or later'), findsOneWidget);
    expect(find.text('App purani ho gayi hai. Barah-e-karam app update karein.'), findsOneWidget);
    expect(find.text('Update the app'), findsOneWidget);
    expect(find.text('Your farm today'), findsNothing);
  });
}
