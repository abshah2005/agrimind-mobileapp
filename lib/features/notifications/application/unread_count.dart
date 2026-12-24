import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/result.dart';
import '../../auth/auth.dart';
import '../data/notifications_repository.dart';

/// Unread notices for the bell badge. Polled on the live interval while signed in, and again
/// whenever the app comes back to the foreground; the inbox and push handling set it directly
/// after a read. Push (note 0004) covers the background.
class UnreadCountController extends Notifier<int> {
  @override
  int build() {
    // A sign-in change rebuilds this; each build owns its own timer and listener.
    final username = ref.watch(currentUserProvider.select((u) => u?.username));
    if (username == null) return 0;
    final timer = Timer.periodic(AppConfig.livePollInterval, (_) => refresh());
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      timer.cancel();
      lifecycle.dispose();
    });
    Future.microtask(refresh);
    return 0;
  }

  Future<void> refresh() async {
    final result = await ref.read(notificationsRepositoryProvider).unreadCount();
    if (!ref.mounted) return;
    if (result case Success(:final data)) state = data;
  }

  void set(int unread) => state = unread < 0 ? 0 : unread;
}

final unreadCountProvider = NotifierProvider<UnreadCountController, int>(UnreadCountController.new);
