import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth.dart';
import '../features/notifications/notifications.dart';
import 'router/app_router.dart';

/// Joins push to navigation, which only the app layer may do:
///
/// - offers "Know when your field needs you" once, right after sign-in (never on sign-in itself,
///   never before a forced password change);
/// - opens the screen of a notification the farmer tapped (background or closed app), marking
///   it read;
/// - shows notices that arrive while the app is open (in-app banner).
class PushCoordinator extends ConsumerStatefulWidget {
  const PushCoordinator({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushCoordinator> createState() => _PushCoordinatorState();
}

class _PushCoordinatorState extends ConsumerState<PushCoordinator> {
  StreamSubscription<PushMessage>? _opened;
  bool _offered = false;

  @override
  void initState() {
    super.initState();
    _opened = ref.read(pushControllerProvider.notifier).opened.listen(_open);
  }

  @override
  void dispose() {
    _opened?.cancel();
    super.dispose();
  }

  void _open(PushMessage m) => openNotice(
        read: ref.read,
        go: ref.read(appRouterProvider).go,
        link: m.link,
        notificationId: m.notificationId,
      );

  void _maybeOffer() {
    if (_offered) return;
    final user = ref.read(currentUserProvider);
    if (user == null || user.mustChangePassword) return;
    if (!ref.read(pushControllerProvider.notifier).shouldOfferPermission) return;
    _offered = true;
    ref.read(appRouterProvider).push(NotificationsRoutes.permission);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pushControllerProvider, (_, __) => _maybeOffer());
    ref.listen(currentUserProvider, (_, user) {
      if (user == null) _offered = false;
      _maybeOffer();
    });
    return InAppNoticeHost(onOpen: _open, child: widget.child);
  }
}
