import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../models/push_message.dart';

/// The phone side of push: permission, the FCM token and incoming messages. An interface so
/// widget tests and phones without Google Play services use a stand-in.
abstract interface class PushMessaging {
  Future<PushPermission> permission();
  Future<PushPermission> requestPermission();
  Future<String?> token();
  Future<void> deleteToken();
  Stream<String> get tokenRefreshes;

  /// Messages that arrive while the app is open (Android shows nothing by itself then).
  Stream<PushMessage> get foregroundMessages;

  /// The farmer tapped a notification while the app was in the background.
  Stream<PushMessage> get openedMessages;

  /// The notification that launched the app from closed, if any (once).
  Future<PushMessage?> initialMessage();
}

/// Push is off: no Firebase on this phone, or in tests.
class DisabledPushMessaging implements PushMessaging {
  const DisabledPushMessaging();

  @override
  Future<PushPermission> permission() async => PushPermission.denied;
  @override
  Future<PushPermission> requestPermission() async => PushPermission.denied;
  @override
  Future<String?> token() async => null;
  @override
  Future<void> deleteToken() async {}
  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();
  @override
  Stream<PushMessage> get openedMessages => const Stream.empty();
  @override
  Future<PushMessage?> initialMessage() async => null;
}

/// FCM through firebase_messaging.
///
/// It uses the registration-token API (`getToken`, `onTokenRefresh`, `deleteToken`), which
/// firebase_messaging 17.2 marks deprecated in favour of Firebase Installation IDs
/// (`register` / `onRegistered`). The AgriMind backend sends with the FCM HTTP v1 API to
/// registration tokens (backend ADR-0022, `POST /push-devices`), so tokens are what it needs;
/// moving to installation IDs is a backend change first.
class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging([FirebaseMessaging? messaging]) : _fcm = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _fcm;

  static PushPermission _map(AuthorizationStatus s) => switch (s) {
        AuthorizationStatus.authorized || AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.denied || AuthorizationStatus.deniedPermanently => PushPermission.denied,
        AuthorizationStatus.notDetermined => PushPermission.notDetermined,
      };

  static PushMessage _message(RemoteMessage m) =>
      PushMessage.fromData(m.data, title: m.notification?.title, body: m.notification?.body);

  @override
  Future<PushPermission> permission() async => _map((await _fcm.getNotificationSettings()).authorizationStatus);

  @override
  Future<PushPermission> requestPermission() async => _map((await _fcm.requestPermission()).authorizationStatus);

  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _fcm.getToken();

  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => _fcm.deleteToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages => FirebaseMessaging.onMessage.map(_message);

  @override
  Stream<PushMessage> get openedMessages => FirebaseMessaging.onMessageOpenedApp.map(_message);

  @override
  Future<PushMessage?> initialMessage() async {
    final m = await _fcm.getInitialMessage();
    return m == null ? null : _message(m);
  }
}

final pushMessagingProvider = Provider<PushMessaging>((ref) {
  return ref.watch(firebaseBootstrapProvider).pushReady ? FirebasePushMessaging() : const DisabledPushMessaging();
});
