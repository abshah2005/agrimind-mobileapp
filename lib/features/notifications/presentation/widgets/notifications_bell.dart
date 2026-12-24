import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../application/unread_count.dart';
import '../../notifications_routes.dart';

/// The bell in the Home header (design: M-Home), with the unread count.
class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    final c = context.colors;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => context.go(NotificationsRoutes.inbox),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread', style: context.type.badge.copyWith(color: c.onDanger)),
        backgroundColor: c.danger.solid,
        child: const Icon(AppIcons.bell),
      ),
    );
  }
}
