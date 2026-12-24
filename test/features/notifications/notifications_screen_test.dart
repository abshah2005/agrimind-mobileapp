import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

Future<FakeNotificationsRepository> openInbox(WidgetTester tester) async {
  final repo = FakeNotificationsRepository();
  await pumpApp(tester,
      session: const Authenticated(demoFarmer), notificationsRepository: repo, now: DateTime.utc(2026, 12, 11, 12));
  await tester.tap(find.byTooltip('Notifications, 2 unread'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('the Home bell shows the unread count', (tester) async {
    await pumpApp(tester, session: const Authenticated(demoFarmer));
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
  });

  testWidgets('inbox: grouped, newest first, older pages on request', (tester) async {
    await openInbox(tester);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Notice 1'), findsOneWidget);
    expect(find.text('Unread (2)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Load older'), 300,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
    await tester.tap(find.text('Load older'));
    await tester.pumpAndSettle();
    expect(find.text('Notice 4'), findsOneWidget);
    expect(find.text('Load older'), findsNothing);
  });

  testWidgets('tapping a notice marks it read and opens its screen', (tester) async {
    final repo = await openInbox(tester);
    await tester.tap(find.text('Notice 1'));
    await tester.pumpAndSettle();
    expect(repo.read, contains(1));
    // Pump notice → the Pump tab.
    expect(find.text('About 1,500 L per minute'), findsOneWidget);
  });

  testWidgets('mark all read and the Unread filter', (tester) async {
    final repo = await openInbox(tester);
    await tester.tap(find.text('Unread (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Notice 3'), findsNothing);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(repo.readAllCalls, 1);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('settings: language switch and alert kinds', (tester) async {
    final session = FakeSessionController(const Authenticated(demoFarmer));
    final repo = FakeNotificationsRepository();
    await pumpApp(tester,
        session: const Authenticated(demoFarmer), notificationsRepository: repo, sessionController: session);
    await tester.tap(find.byTooltip('Notifications, 2 unread'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Notification settings'), 300,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
    await tester.tap(find.text('Notification settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(session.profileUpdates, [
      {'preferred_language': 'ur'},
    ]);
    expect(find.textContaining('Notifications now in'), findsOneWidget);

    // Locked categories are shown on and cannot be switched.
    expect(find.text('Always on'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Pump events'));
    await tester.pumpAndSettle();
    expect(repo.saved.single.firstWhere((p) => p.category == 'pump').inApp, isFalse);
  });
}
