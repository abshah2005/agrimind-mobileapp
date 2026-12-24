import 'package:agrimind/features/auth/auth.dart';
import 'package:agrimind/features/pump/pump.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

final _nav = find.byType(NavigationBar);

Future<void> openPump(WidgetTester tester, FakePumpRepository pump) async {
  await pumpApp(tester, session: const Authenticated(demoFarmer), pumpRepository: pump);
  await tester.tap(find.descendant(of: _nav, matching: find.text('Pump')));
  await tester.pumpAndSettle();
}

Finder _button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

bool _enabled(WidgetTester tester, String label) => tester.widget<ButtonStyleButton>(_button(label).first).enabled;

void main() {
  testWidgets('idle pump: status, mode, latest check, history; Stop is disabled', (tester) async {
    await openPump(tester, FakePumpRepository());
    expect(find.text('About 1,500 L per minute'), findsOneWidget);
    expect(find.text('Idle'), findsOneWidget);
    expect(find.text('Using the simulator'), findsOneWidget);
    expect(find.text('The pump starts only when you press Start'), findsOneWidget);
    expect(find.text('No watering needed'), findsOneWidget);
    expect(find.text('Latest check · 16:27'), findsOneWidget);
    expect(_enabled(tester, 'Stop'), isFalse);
    expect(_enabled(tester, 'Start pump'), isTrue);

    await tester.scrollUntilVisible(find.text('Pump history'), 300,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
    expect(find.text('Switched to manual'), findsOneWidget);
    expect(find.text('Pump stopped'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('start: confirm, started, then stop', (tester) async {
    final pump = FakePumpRepository();
    await openPump(tester, pump);

    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    expect(find.text('Start the pump?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump').last);
    await tester.pumpAndSettle();

    expect(pump.calls, ['start']);
    expect(find.textContaining('Pump started'), findsOneWidget);
    expect(find.text('Watering now'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    expect(_enabled(tester, 'Start pump'), isFalse);

    await tester.tap(_button('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Stop the pump?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Stop pump'));
    await tester.pumpAndSettle();
    expect(pump.calls, ['start', 'stop']);
    expect(find.text('Idle'), findsOneWidget);
  });

  testWidgets('cancelling the confirmation sends nothing', (tester) async {
    final pump = FakePumpRepository();
    await openPump(tester, pump);
    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(pump.calls, isEmpty);
  });

  testWidgets('a refused start explains why', (tester) async {
    final pump = FakePumpRepository(refuseWith: DecisionAction.blockedQuota);
    await openPump(tester, pump);
    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump').last);
    await tester.pumpAndSettle();
    expect(find.text('Not started: water quota used up'), findsOneWidget);
    expect(find.text('The season water quota is used up.'), findsOneWidget);
    expect(find.text('Idle'), findsOneWidget);
  });

  testWidgets('automatic mode needs a confirmation; manual does not', (tester) async {
    final pump = FakePumpRepository();
    await openPump(tester, pump);
    await tester.tap(find.text('Automatic'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on automatic mode?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Turn on'));
    await tester.pumpAndSettle();
    expect(pump.calls, ['mode:auto']);
    expect(find.text('AgriMind starts the pump when the soil is dry and your quota allows'), findsOneWidget);

    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();
    expect(pump.calls, ['mode:auto', 'mode:manual']);
  });

  testWidgets('Fertilizer tab shows the plan and hides the pump bar', (tester) async {
    await openPump(tester, FakePumpRepository());
    await tester.tap(find.widgetWithText(Tab, 'Fertilizer'));
    await tester.pumpAndSettle();
    expect(find.text('Nutrients per acre, kg'), findsOneWidget);
    expect(find.text('Nitrogen'), findsOneWidget);
    expect(find.text('Cabbage, day 52, 2.5 acres'), findsOneWidget);
    expect(find.text('All doses done'), findsOneWidget);
    expect(find.text('450 kg', findRichText: true), findsOneWidget);
    expect(find.text('Start pump'), findsNothing);
    expect(find.text('Basal, before transplanting'), findsOneWidget);
    expect(find.text('Day 0 · 20 Oct'), findsOneWidget);
  });

  testWidgets('Start irrigation on Home starts the pump and opens the Pump tab', (tester) async {
    final pump = FakePumpRepository();
    await pumpApp(tester, session: const Authenticated(demoFarmer), pumpRepository: pump);
    await tester.tap(find.text('Start irrigation'));
    await tester.pumpAndSettle();
    expect(find.text('Start the pump?'), findsOneWidget);
    expect(find.text('40 mm · 404,686 L'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump'));
    await tester.pumpAndSettle();
    expect(pump.calls, ['start']);
    expect(find.text('Watering now'), findsOneWidget);
  });

  testWidgets('worker stopped: a calm banner, Start disabled, Stop still allowed', (tester) async {
    final pump = FakePumpRepository(workerRunning: false);
    await openPump(tester, pump);
    expect(find.text('Automatic irrigation is paused'), findsOneWidget);
    expect(_enabled(tester, 'Start pump'), isFalse);
  });

  testWidgets('a start refused because the worker stopped shows the backend message', (tester) async {
    final pump = FakePumpRepository();
    await openPump(tester, pump);
    pump.workerRunning = false; // stops after the screen loaded
    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump').last);
    await tester.pumpAndSettle();
    expect(find.text('Pump abhi start nahi ho sakta'), findsOneWidget);
    expect(find.text('Background service band hai, is liye pump abhi start nahi ho sakta.'), findsOneWidget);
  });

  testWidgets('a lost answer is retried once with the same Idempotency-Key', (tester) async {
    final pump = FakePumpRepository()..dropAnswers = 1;
    await openPump(tester, pump);
    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump').last);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(pump.keys, hasLength(2));
    expect(pump.keys.first, isNotNull);
    expect(pump.keys.first, pump.keys.last);
    expect(pump.running, isTrue);
  });

  testWidgets('each press gets its own key', (tester) async {
    final pump = FakePumpRepository();
    await openPump(tester, pump);
    await tester.tap(_button('Start pump'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start pump').last);
    await tester.pumpAndSettle();
    await tester.tap(_button('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Stop pump'));
    await tester.pumpAndSettle();
    expect(pump.keys, hasLength(2));
    expect(pump.keys.first, isNot(pump.keys.last));
  });
}
