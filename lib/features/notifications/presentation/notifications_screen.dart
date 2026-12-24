import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/tokens.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';
import '../../auth/auth.dart';
import '../application/inbox_controller.dart';
import '../application/notice_routing.dart';
import '../models/app_notification.dart';
import '../notifications_routes.dart';
import 'widgets/notification_tile.dart';

/// Notifications inbox (design: M-Notifs): All / Unread, grouped Today / Earlier, newest first.
/// A tap marks the notice read and opens its screen.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(inboxProvider);
    final controller = ref.read(inboxProvider.notifier);
    final today = ref.watch(todayProvider);
    final rtl = ref.watch(currentUserProvider)?.language.isRtl ?? false;
    final todays = [
      for (final n in inbox.items)
        if (DayKey.ofInstant(n.createdAt) == today) n
    ];
    final earlier = [
      for (final n in inbox.items)
        if (DayKey.ofInstant(n.createdAt) != today) n
    ];

    Widget group(String label, List<AppNotification> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel(label),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: context.colors.borderSubtle),
                    NotificationTile(
                      notice: items[i],
                      today: today,
                      rtl: rtl,
                      onTap: () {
                        final n = items[i];
                        controller.markRead(n.id);
                        if (n.link.screen != NoticeScreen.notifications) {
                          openNotice(read: ref.read, go: context.go, link: n.link);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        );

    return AppScreen(
      title: 'Notifications',
      showBack: true,
      actions: [
        if (inbox.unread > 0) TextButton(onPressed: controller.markAllRead, child: const Text('Mark all read')),
      ],
      below: Align(
        alignment: Alignment.centerLeft,
        child: AppSegmented<bool>(
          semanticLabel: 'Show',
          segments: [(false, 'All'), (true, inbox.unread > 0 ? 'Unread (${inbox.unread})' : 'Unread')],
          selected: inbox.unreadOnly,
          onChanged: controller.setUnreadOnly,
        ),
      ),
      onRefresh: controller.refresh,
      body: switch (inbox) {
        InboxState(loading: true) => const SkeletonList(count: 4, itemHeight: 72),
        InboxState(:final error?) when inbox.items.isEmpty => ErrorState(error: error, onRetry: controller.refresh),
        InboxState(:final items) when items.isEmpty => EmptyState(
            icon: AppIcons.bell,
            title: inbox.unreadOnly ? 'Nothing unread' : 'No notifications yet',
            message: 'Pump runs, irrigation reminders, sensor alerts and prices will show here.',
          ),
        _ => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (todays.isNotEmpty) group('Today', todays),
              if (earlier.isNotEmpty) group('Earlier', earlier),
              if (inbox.hasMore)
                Padding(
                  padding: EdgeInsets.only(top: context.space.s3),
                  child: AppButton(
                    label: 'Load older',
                    variant: AppButtonVariant.secondary,
                    loading: inbox.loadingMore,
                    expand: true,
                    onPressed: controller.loadMore,
                  ),
                ),
              SizedBox(height: context.space.s4),
              TextButton.icon(
                onPressed: () => context.go(NotificationsRoutes.settings),
                icon: const Icon(AppIcons.settings),
                label: const Text('Notification settings'),
              ),
            ],
          ),
      },
    );
  }
}
