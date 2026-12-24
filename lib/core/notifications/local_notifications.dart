import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Android notification channels. The IDs must match what the backend puts in
/// `android.notification.channel_id` (backend ADR-0022) exactly.
abstract final class NotificationChannels {
  /// Urgent and warning notices (pump problems, quota used up), high priority.
  static const String alerts = 'agrimind_alerts';

  /// Everything else.
  static const String updates = 'agrimind_updates';

  /// The monochrome drop in android/app/src/main/res/drawable.
  static const String smallIcon = 'ic_stat_agrimind';
}

/// Creates the two channels (Android 8+). Each is its own entry in the phone's notification
/// settings, so a farmer can also tune them there. Safe to call on every launch.
Future<void> createNotificationChannels([FlutterLocalNotificationsPlugin? plugin]) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final p = plugin ?? FlutterLocalNotificationsPlugin();
    await p.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings(NotificationChannels.smallIcon)),
    );
    final android = p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      NotificationChannels.alerts,
      'Alerts',
      description: 'Pump problems, quota used up and other notices that need you now',
      importance: Importance.high,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      NotificationChannels.updates,
      'Updates',
      description: 'Pump runs, irrigation reminders, prices and announcements',
    ));
  } catch (e) {
    debugPrint('Notification channels not created: $e');
  }
}
