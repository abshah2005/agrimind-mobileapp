import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

Future<FakeFieldsRepository> openMyField(WidgetTester tester) async {
  final repo = FakeFieldsRepository(fields: [field(), field(id: 2, name: 'Canal Side Carrots', crop: 'Carrot')]);
  await pumpApp(tester,
      session: const Authenticated(demoFarmer), fieldsRepository: repo, now: DateTime.utc(2026, 12, 11, 12));
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('My field'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('shows the field details, location and sensor', (tester) async {
    await openMyField(tester);
    expect(find.text('Field details'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Raiwind Road Cabbage'), findsOneWidget);
    expect(find.text('Cabbage'), findsOneWidget);
    expect(find.text('20 Oct 2026'), findsOneWidget);
    expect(find.text('Day 52 of the season'), findsOneWidget);
    expect(find.text('Unsaved changes'), findsNothing);

    await tester.scrollUntilVisible(find.text('How to reconnect'), 300, scrollable: _vertical);
    expect(find.text('esp32-01'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Last reading 1 h 18 min ago'), findsOneWidget);
  });

  testWidgets('editing shows the save bar; Save sends only the change', (tester) async {
    final repo = await openMyField(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Raiwind Road Cabbage'), 'Raiwind Plot');
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(repo.updates, [
      {'name': 'Raiwind Plot'},
    ]);
    expect(find.textContaining('Field saved'), findsOneWidget);
    expect(find.text('Unsaved changes'), findsNothing);
  });

  testWidgets('crop is picked from a sheet; Discard puts it back', (tester) async {
    final repo = await openMyField(tester);
    await tester.tap(find.text('Cabbage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Green chilli'));
    await tester.pumpAndSettle();
    expect(find.text('Green chilli'), findsOneWidget);
    expect(find.text('Unsaved changes'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Cabbage'), findsOneWidget);
    expect(repo.updates, isEmpty);
  });

  testWidgets('invalid input is not sent', (tester) async {
    final repo = await openMyField(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '2.5'), '0');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('The size must be more than 0'), findsOneWidget);
    expect(repo.updates, isEmpty);
  });

  testWidgets('leaving with unsaved changes asks first', (tester) async {
    await openMyField(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Raiwind Road Cabbage'), 'X');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(find.text('More'), findsWidgets);
    expect(find.text('Field details'), findsNothing);
  });

  testWidgets('remove asks, removes and goes back', (tester) async {
    final repo = await openMyField(tester);
    await tester.scrollUntilVisible(find.text('Remove field'), 300, scrollable: _vertical);
    // Bring it clear of the navigation bar before tapping.
    await tester.drag(_vertical, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove field'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Raiwind Road Cabbage?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Remove field'));
    await tester.pumpAndSettle();
    expect(repo.removed, [1]);
    expect(find.text('Raiwind Road Cabbage removed'), findsOneWidget);
    expect(find.text('Canal Side Carrots'), findsOneWidget);
  });
}
