import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

void main() {
  testWidgets('shows the field, today\'s tasks, stats, price and quota', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));

    expect(find.text('Raiwind Road Cabbage'), findsOneWidget);
    expect(find.text('Day 52'), findsOneWidget);
    expect(find.text('To do today'), findsOneWidget);
    expect(find.text('Updated 16:59'), findsOneWidget);
    expect(find.text('Irrigate 40 mm'), findsOneWidget);
    expect(find.text('Sell cabbage now'), findsOneWidget);
    expect(find.text('Sensor offline'), findsOneWidget);
    expect(find.text('Start irrigation'), findsOneWidget);

    expect(find.text('Soil moisture'), findsWidgets);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('All of it today'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Season quota'), 300);
    expect(find.text('Cabbage price'), findsOneWidget);
    expect(find.text('6.92M L left'), findsOneWidget);
    expect(find.text('450 kg left'), findsOneWidget);
  });

  testWidgets('switching fields from the sheet', (tester) async {
    await pumpApp(
      tester,
      session: const Authenticated(demoFarmer),
      fieldsRepository: FakeFieldsRepository(fields: [
        field(),
        field(id: 2, name: 'Canal Side Carrots', crop: 'Carrot', online: true),
      ]),
    );

    await tester.tap(find.text('Raiwind Road Cabbage'));
    await tester.pumpAndSettle();
    expect(find.text('Switch field'), findsOneWidget);
    expect(find.text('2 fields'), findsOneWidget);

    await tester.tap(find.text('Canal Side Carrots'));
    await tester.pumpAndSettle();
    expect(find.text('Switch field'), findsNothing);
    expect(find.text('Canal Side Carrots'), findsOneWidget);
    expect(find.text('Sensor offline'), findsNothing);
  });

  testWidgets('no fields shows the empty state', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer), fieldsRepository: FakeFieldsRepository(fields: []));
    expect(find.text('No fields yet'), findsOneWidget);
  });

  testWidgets('fields failing to load offers Try again', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer), fieldsRepository: FakeFieldsRepository(fail: true));
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a quota ledger failure only affects its own card', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer), quotaRepository: FakeQuotaRepository(fail: true));
    expect(find.text('Irrigate 40 mm'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('quota ledger cannot be reached'), 300);
    expect(find.textContaining('quota ledger cannot be reached'), findsOneWidget);
  });

  testWidgets('Start irrigation goes to the Pump tab', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));
    await tester.tap(find.text('Start irrigation'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Pump'), findsNothing);
    expect(find.text('Coming soon'), findsOneWidget);
  });
}
