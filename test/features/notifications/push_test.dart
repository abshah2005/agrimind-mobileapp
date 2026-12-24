import 'package:agrimind/features/auth/auth.dart';
import 'package:agrimind/features/notifications/notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

void main() {
  test('push data from the backend', () {
    final m = PushMessage.fromData(
      {
        'notification_id': '42',
        'kind': 'pump.finished',
        'category': 'pump',
        'severity': 'good',
        'screen': 'pump',
        'field_id': '11'
      },
      title: 'Aabpashi mukammal',
      body: '404,686 litre',
    );
    expect(m.notificationId, 42);
    expect(m.link.screen, NoticeScreen.pump);
    expect(m.link.fieldId, 11);
    expect(m.severity, NoticeSeverity.good);

    final prices = PushMessage.fromData({'notification_id': '7', 'screen': 'prices', 'crop': 'Cabbage'});
    expect(prices.link.crop, 'Cabbage');
    expect(PushMessage.fromData(const {}).link.screen, NoticeScreen.notifications);
  });

  testWidgets('first sign-in offers notifications; allowing registers this phone', (tester) async {
    final push = FakePushMessaging();
    final devices = FakePushDevicesRepository();
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push, pushDevices: devices);

    expect(find.text('Know when your field needs you'), findsOneWidget);
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(push.asked, 1);
    expect(devices.registered, [('fcm-token-0123456789abcdef', '0.2.0+17')]);
    expect(find.text('Your farm today'), findsOneWidget);
  });

  testWidgets('"Not now" goes home and is not asked again', (tester) async {
    final push = FakePushMessaging();
    final devices = FakePushDevicesRepository();
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push, pushDevices: devices);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(push.asked, 0);
    expect(devices.registered, isEmpty);
    expect(find.text('Your farm today'), findsOneWidget);
  });

  testWidgets('already allowed: registers at once, no offer; a new token is registered too', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    final devices = FakePushDevicesRepository();
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push, pushDevices: devices);
    expect(find.text('Know when your field needs you'), findsNothing);
    expect(devices.registered, hasLength(1));

    push.refreshes.add('fcm-token-new-0123456789');
    await tester.pumpAndSettle();
    expect(devices.registered.last.$1, 'fcm-token-new-0123456789');
  });

  testWidgets('not offered before a forced password change', (tester) async {
    const mustChange = AppUser(username: 'a', name: 'A', role: UserRole.farmer, mustChangePassword: true);
    await pumpApp(tester, session: const Authenticated(mustChange), pushMessaging: FakePushMessaging());
    expect(find.text('Know when your field needs you'), findsNothing);
  });

  testWidgets('signing out deletes the token', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    final session = FakeSessionController(const Authenticated(demoFarmer));
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push, sessionController: session);
    await session.signOut();
    await tester.pumpAndSettle();
    expect(push.deleted, 1);
  });

  testWidgets('a notice while the app is open shows the banner; View opens it', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push);
    push.foreground.add(PushMessage.fromData(
      {'notification_id': '9', 'severity': 'warn', 'screen': 'quota'},
      title: 'Quota 80% used',
      body: 'Rabi 2026-27',
    ));
    await tester.pumpAndSettle();
    expect(find.text('Quota 80% used'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'View'));
    await tester.pumpAndSettle();
    expect(find.text('Quota 80% used'), findsNothing);
    expect(find.text('My quota'), findsWidgets);
  });

  testWidgets('the banner goes by itself', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push);
    push.foreground.add(PushMessage.fromData(const {'screen': 'pump'}, title: 'Pump started'));
    await tester.pumpAndSettle();
    expect(find.text('Pump started'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Pump started'), findsNothing);
  });

  testWidgets('tapping a phone notification opens its screen and marks it read', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    final inbox = FakeNotificationsRepository();
    await pumpApp(tester,
        session: const Authenticated(demoFarmer), pushMessaging: push, notificationsRepository: inbox);
    push.opened.add(PushMessage.fromData(const {'notification_id': '5', 'screen': 'pump', 'field_id': '1'}));
    await tester.pumpAndSettle();
    expect(inbox.read, [5]);
    expect(find.text('About 1,500 L per minute'), findsOneWidget);
  });

  testWidgets('a notification that launched the app is opened once signed in', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted)
      ..launchedFrom = PushMessage.fromData(const {'notification_id': '6', 'screen': 'notifications'});
    await pumpApp(tester, session: const Authenticated(demoFarmer), pushMessaging: push);
    expect(find.text('Notifications'), findsWidgets);
    expect(find.text('Mark all read'), findsOneWidget);
  });

  testWidgets('settings: phone switches, quiet hours and a test notification', (tester) async {
    final push = FakePushMessaging(current: PushPermission.granted);
    final devices = FakePushDevicesRepository();
    final session = FakeSessionController(const Authenticated(demoFarmer));
    final inbox = FakeNotificationsRepository();
    await pumpApp(
      tester,
      session: const Authenticated(demoFarmer),
      pushMessaging: push,
      pushDevices: devices,
      sessionController: session,
      notificationsRepository: inbox,
    );
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language and which alerts you get'));
    await tester.pumpAndSettle();

    final scrollable = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
    await tester.scrollUntilVisible(find.text('Send test notification'), 300, scrollable: scrollable);
    await tester.ensureVisible(find.text('10 pm to 6 am'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 pm to 6 am'));
    await tester.pumpAndSettle();
    expect(session.profileUpdates.last, {'quiet_hours_start': 22, 'quiet_hours_end': 6});

    await tester.scrollUntilVisible(find.text('Send test notification'), 300, scrollable: scrollable);
    await tester.drag(scrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send test notification'));
    await tester.pumpAndSettle();
    expect(devices.tests, 1);
    expect(find.text('Sent. It should arrive in a few seconds.'), findsOneWidget);

    await tester.ensureVisible(find.text('Notify this phone').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notify this phone').first);
    await tester.pumpAndSettle();
    expect(inbox.saved.last.firstWhere((p) => p.category == 'pump').push, isFalse);
  });
}
