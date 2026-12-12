import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

Future<void> openIrrigation(WidgetTester tester, {FakeIrrigationRepository? repo}) async {
  await pumpApp(
    tester,
    session: const Authenticated(demoFarmer),
    irrigationRepository: repo,
    now: DateTime.utc(2026, 12, 11, 12),
  );
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Irrigation')));
  await tester.pumpAndSettle();
}

/// The screen's vertical scroll (the forecast row scrolls horizontally too).
final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

void main() {
  testWidgets('shows today\'s decision, the amount for the field and the reason', (tester) async {
    await openIrrigation(tester);
    expect(find.text('Action today'), findsOneWidget);
    expect(find.text(' · 16:59'), findsOneWidget);
    expect(find.text('Irrigate 40 mm'), findsOneWidget);
    expect(find.text('404,686 L for 2.5 acres'), findsOneWidget);
    expect(find.text('Soil is dry.'), findsOneWidget);
    expect(find.text('2 pts below trigger'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Partly simulated'), findsOneWidget);
  });

  testWidgets('skip today, then undo; Home follows', (tester) async {
    await openIrrigation(tester);
    await tester.tap(find.text('Skip today'));
    await tester.pumpAndSettle();
    expect(find.text('Skipped for today'), findsOneWidget);
    expect(find.text('Start irrigation'), findsNothing);

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.text('Irrigation skipped today'), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Irrigation')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo skip'));
    await tester.pumpAndSettle();
    expect(find.text('Action today'), findsOneWidget);
    expect(find.text('Start irrigation'), findsOneWidget);
  });

  testWidgets('chart range switches between 1H, 24H and 7D', (tester) async {
    await openIrrigation(tester);
    expect(find.text('Watered'), findsOneWidget);
    await tester.tap(find.text('7D'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Last reading'), findsOneWidget);
    await tester.tap(find.text('1H'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Last reading'), findsOneWidget);
  });

  testWidgets('what-if asks the backend when the slider is released', (tester) async {
    final repo = FakeIrrigationRepository();
    await openIrrigation(tester, repo: repo);
    await tester.scrollUntilVisible(find.byType(Slider), 300, scrollable: _vertical);
    await tester.pumpAndSettle();
    // Starts at the live reading (23%): below the trigger.
    expect(find.text('2 pts below the trigger'), findsOneWidget);
    expect(repo.whatIfAsked, [23.0]);

    // Drag to the right end (50%).
    await tester.drag(find.byType(Slider), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(repo.whatIfAsked.last, 50.0);
    expect(find.text('No irrigation needed'), findsOneWidget);
    expect(find.text('25 pts above the trigger'), findsOneWidget);
  });

  testWidgets('forecast and policy comparison', (tester) async {
    await openIrrigation(tester);
    await tester.scrollUntilVisible(find.text('Policy comparison'), 300, scrollable: _vertical);
    await tester.pumpAndSettle();
    expect(find.text('7-day forecast'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1.3 mm'), findsOneWidget);
    expect(find.text('LSTM model'), findsOneWidget);
    expect(find.text('Fixed schedule'), findsOneWidget);
    expect(find.text('Baseline'), findsOneWidget);
    expect(find.text('38.4% saved'), findsOneWidget);
    // The fixture advice comes from the rule.
    expect(find.textContaining('Expert rule · in use', findRichText: true), findsOneWidget);
  });
}
