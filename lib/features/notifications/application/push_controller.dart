import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/platform/app_version.dart';
import '../../../core/prefs/local_prefs.dart';
import '../../auth/auth.dart';
import '../data/push_devices_repository.dart';
import '../data/push_messaging.dart';
import '../models/push_message.dart';
import 'inbox_controller.dart';
import 'unread_count.dart';

@immutable
class PushState {
  const PushState(
      {this.available = false,
      this.permission = PushPermission.notDetermined,
      this.permissionChecked = false,
      this.registered = false,
      this.serverConfigured});

  /// Firebase is set up on this phone.
  final bool available;
  final PushPermission permission;

  /// [permission] has been read from the phone for this sign-in.
  final bool permissionChecked;

  /// The FCM token is registered with the backend for this session.
  final bool registered;

  /// The backend has an FCM key (`push_configured`); null until the first registration.
  final bool? serverConfigured;

  PushState copyWith({PushPermission? permission, bool? registered, bool? serverConfigured}) => PushState(
        available: available,
        permission: permission ?? this.permission,
        permissionChecked: permissionChecked || permission != null,
        registered: registered ?? this.registered,
        serverConfigured: serverConfigured ?? this.serverConfigured,
      );
}

/// Phone push for the signed-in user (backend ADR-0022, mobile note 0004):
///
/// - after sign-in, when the phone allows notifications: register the FCM token
///   (`POST /push-devices`), again on every token refresh and on every launch (which also keeps
///   `app_version` current after an update);
/// - on sign-out: delete the token, so the next person on this phone gets a fresh one (the
///   backend already dropped the registration with the session);
/// - a message while the app is open: the in-app banner, the badge and the inbox refresh;
/// - a tap on a notification: handed to [opened], which the app layer routes.
class PushController extends Notifier<PushState> {
  final StreamController<PushMessage> _opened = StreamController<PushMessage>.broadcast();
  final List<StreamSubscription<Object?>> _subs = [];
  String? _signedInAs;
  bool _initialHandled = false;

  /// Notifications the farmer tapped (background or closed app).
  Stream<PushMessage> get opened => _opened.stream;

  PushMessaging get _messaging => ref.read(pushMessagingProvider);

  @override
  PushState build() {
    // Only Firebase availability rebuilds this controller (Riverpod 3 recreates a notifier on
    // every rebuild). Sign-in changes are listened to, so the subscriptions below live as long
    // as the app.
    final available = ref.watch(firebaseBootstrapProvider).pushReady;
    ref.onDispose(_cancel);
    if (!available) return const PushState();

    final messaging = ref.watch(pushMessagingProvider);
    _subs
      ..add(messaging.foregroundMessages.listen(_onForeground))
      ..add(messaging.openedMessages.listen(_opened.add))
      ..add(messaging.tokenRefreshes.listen((t) {
        if (_signedInAs != null) _register(t);
      }));
    ref.listen<String?>(
      currentUserProvider.select((u) => u?.username),
      (previous, username) => _onUserChanged(username),
      fireImmediately: true,
    );
    return const PushState(available: true);
  }

  void _onUserChanged(String? username) {
    final previous = _signedInAs;
    _signedInAs = username;
    if (username == previous) return;
    if (previous != null) {
      // A fresh token for whoever signs in next on this phone.
      unawaited(_messaging.deleteToken().catchError((Object _) {}));
      state = PushState(available: state.available);
    }
    if (username != null) Future.microtask(_onSignedIn);
  }

  Future<void> _onSignedIn() async {
    final permission = await _messaging.permission();
    if (!ref.mounted) return;
    state = state.copyWith(permission: permission);
    if (permission == PushPermission.granted) await registerToken();
    if (!_initialHandled) {
      _initialHandled = true;
      final initial = await _messaging.initialMessage();
      if (initial != null) _opened.add(initial);
    }
  }

  /// Should the "Know when your field needs you" screen show now? Once, after sign-in, before
  /// the phone itself has been asked.
  bool get shouldOfferPermission =>
      state.available &&
      state.permissionChecked &&
      _signedInAs != null &&
      state.permission == PushPermission.notDetermined &&
      !ref.read(localPrefsProvider).pushPermissionAsked;

  /// The farmer chose "Turn on notifications": the phone asks next (Android 13+).
  Future<PushPermission> requestPermission() async {
    await ref.read(localPrefsProvider).setPushPermissionAsked();
    if (!state.available) return PushPermission.denied;
    final permission = await _messaging.requestPermission();
    if (!ref.mounted) return permission;
    state = state.copyWith(permission: permission);
    if (permission == PushPermission.granted) await registerToken();
    return permission;
  }

  /// "Not now": the inbox keeps working; the switch in settings can turn push on later.
  Future<void> declineForNow() => ref.read(localPrefsProvider).setPushPermissionAsked();

  Future<void> registerToken() async {
    final token = await _messaging.token().catchError((Object _) => null);
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    final version = ref.read(appVersionProvider).toString();
    final result = await ref.read(pushDevicesRepositoryProvider).register(token: token, appVersion: version);
    if (!ref.mounted) return;
    if (result case Success(:final data)) state = state.copyWith(registered: true, serverConfigured: data);
  }

  void _onForeground(PushMessage m) {
    ref.read(foregroundNoticeProvider.notifier).show(m);
    ref.read(unreadCountProvider.notifier).refresh();
    ref.invalidate(inboxProvider);
  }

  void _cancel() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _opened.close();
  }
}

final pushControllerProvider = NotifierProvider<PushController, PushState>(PushController.new);

/// The notice shown in the in-app banner (design: M-InApp), cleared after a few seconds.
class ForegroundNoticeController extends Notifier<PushMessage?> {
  static const Duration visibleFor = Duration(seconds: 6);
  Timer? _timer;

  @override
  PushMessage? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(PushMessage m) {
    _timer?.cancel();
    state = m;
    _timer = Timer(visibleFor, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    state = null;
  }
}

final foregroundNoticeProvider =
    NotifierProvider<ForegroundNoticeController, PushMessage?>(ForegroundNoticeController.new);
