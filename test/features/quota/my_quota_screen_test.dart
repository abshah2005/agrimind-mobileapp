import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

Future<void> openMyQuota(WidgetTester tester) async {
  await pumpApp(tester, session: const Authenticated(demoFarmer));
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
  await tester.pumpAndSettle();
  expect(find.text('6.92M L water left'), findsOneWidget);
  await tester.tap(find.text('My quota'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('water and fertilizer left with the waterings estimate', (tester) async {
    await openMyQuota(tester);
    expect(find.text('Rabi 2026-27'), findsOneWidget);
    expect(find.text('Water left'), findsOneWidget);
    expect(find.text('6,920,000 L', findRichText: true), findsOneWidget);
    expect(find.text('2,080,000 of 9,000,000 L used'), findsOneWidget);
    expect(find.text('23% used'), findsOneWidget);
    // One finished run of 403,950 L in the field's history.
    expect(find.text('About 17 more waterings at your average'), findsOneWidget);
    expect(find.text('450 kg', findRichText: true), findsOneWidget);
  });

  testWidgets('check an amount, for water and fertilizer', (tester) async {
    await openMyQuota(tester);
    await tester.scrollUntilVisible(find.text('Check an amount'), 300, scrollable: _vertical);
    await tester.pumpAndSettle();
    expect(find.text('Within quota'), findsOneWidget);
    expect(find.text('Leaves 6,870,000 L (76%)'), findsOneWidget);
    expect(find.textContaining('≈ 4.9 mm on Raiwind Road Cabbage · 33 min of pumping'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, '50,000'), '8000000');
    await tester.pumpAndSettle();
    expect(find.text('Over quota by 1,080,000 L'), findsOneWidget);

    await tester.tap(find.text('Fertilizer').last);
    await tester.pumpAndSettle();
    expect(find.text('Leaves 400 kg (67%)'), findsOneWidget);
  });

  testWidgets('chain records: filter and show all', (tester) async {
    await openMyQuota(tester);
    await tester.scrollUntilVisible(find.text('Show all 8 records'), 300, scrollable: _vertical);
    await tester.pumpAndSettle();
    expect(find.text('View tx'), findsOneWidget);
    await tester.tap(find.text('Show all 8 records'));
    await tester.pumpAndSettle();
    expect(find.text('Quota set'), findsOneWidget);

    await tester.tap(find.text('Quota').last);
    await tester.pumpAndSettle();
    expect(find.text('Water use'), findsNothing);
    expect(find.text('Quota set'), findsOneWidget);
  });

  testWidgets('a new wallet from /auth/me moves the quota to it (fields stay)', (tester) async {
    final quota = FakeQuotaRepository();
    final session = FakeSessionController(const Authenticated(demoFarmer));
    await pumpApp(tester, session: const Authenticated(demoFarmer), quotaRepository: quota, sessionController: session);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    expect(quota.askedFor.last, demoFarmer.farmerAddress);

    const moved = '0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC';
    session.state = const AsyncData(Authenticated(AppUser(
      username: 'ali.raza',
      name: 'Ali Raza',
      role: UserRole.farmer,
      mustChangePassword: false,
      farmerAddress: moved,
    )));
    await tester.pumpAndSettle();
    expect(quota.askedFor.last, moved);
  });
}
