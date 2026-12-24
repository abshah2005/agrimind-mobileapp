import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/error/result.dart';
import '../../../core/ui/ui.dart';
import '../../auth/auth.dart';
import '../application/inbox_controller.dart';
import '../application/push_controller.dart';
import '../data/push_devices_repository.dart';
import '../models/push_message.dart';
import '../application/preferences_controller.dart';
import '../models/app_notification.dart';

/// Notification settings (design: M-NSettings): the language notices are written in, and which
/// kinds of notice the farmer gets. Locked kinds (account, announcements) always stay on.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _setLanguage(BuildContext context, WidgetRef ref, AppLanguage language) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(sessionProvider.notifier).updateProfile({'preferred_language': language.code});
    switch (result) {
      case Success():
        // Old and new notices come back in the new language.
        ref.invalidate(inboxProvider);
        messenger.showSnackBar(SnackBar(content: Text('Notifications now in ${language.label}')));
      case Failure(:final error):
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  static const List<(String, int?, int?)> quietHourChoices = [
    ('Off', null, null),
    ('10 pm to 6 am', 22, 6),
    ('9 pm to 7 am', 21, 7),
    ('11 pm to 5 am', 23, 5),
  ];

  Future<void> _setQuietHours(BuildContext context, WidgetRef ref, int? start, int? end) async {
    final messenger = ScaffoldMessenger.of(context);
    // Both or neither (the backend answers QUIET_HOURS_INCOMPLETE otherwise).
    final result =
        await ref.read(sessionProvider.notifier).updateProfile({'quiet_hours_start': start, 'quiet_hours_end': end});
    if (result case Failure(:final error)) messenger.showSnackBar(SnackBar(content: Text(error.message)));
  }

  Future<void> _sendTest(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(pushDevicesRepositoryProvider).sendTest();
    final message = switch (result) {
      Success(:final data) when !data.configured => 'The server cannot send phone notifications yet.',
      Success(:final data) when data.devices == 0 => 'This phone is not registered for notifications yet.',
      Success() => 'Sent. It should arrive in a few seconds.',
      Failure(:final error) => error.message,
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final push = ref.watch(pushControllerProvider);
    final phoneAllows = push.available && push.permission == PushPermission.granted;
    final prefs = ref.watch(notificationPreferencesProvider);
    final language = user?.language ?? AppLanguage.romanUrdu;

    return AppScreen(
      title: 'Notification settings',
      showBack: true,
      onRefresh: () async => ref.invalidate(notificationPreferencesProvider),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Language'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final l in AppLanguage.values)
                  SheetOption(
                    title: l.label,
                    subtitle: switch (l) {
                      AppLanguage.en => 'Notices in English',
                      AppLanguage.romanUrdu => 'Urdu in English letters',
                      AppLanguage.urdu => 'Urdu script, right to left',
                    },
                    selected: l == language,
                    onTap: () => l == language ? null : _setLanguage(context, ref, l),
                  ),
              ],
            ),
          ),
          SizedBox(height: context.space.s4),
          const SectionLabel('Alerts'),
          switch (prefs) {
            AsyncValue(:final List<NotificationPreference> value) => AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final p in value)
                      SwitchListTile(
                        title: Text(p.label),
                        subtitle: p.locked ? const Text('Always on') : null,
                        value: p.inApp || p.locked,
                        onChanged: p.locked
                            ? null
                            : (v) => ref.read(notificationPreferencesProvider.notifier).change(p.copyWith(inApp: v)),
                      ),
                  ],
                ),
              ),
            AsyncError(:final error) =>
              ErrorState(error: error, onRetry: () => ref.invalidate(notificationPreferencesProvider)),
            _ => const SkeletonList(count: 1, itemHeight: 240),
          },
          SizedBox(height: context.space.s3),
          Text(
            'Turning a kind off hides it from your inbox. Account notices and announcements always arrive.',
            style: context.type.caption.copyWith(color: context.colors.textTertiary),
          ),
          SizedBox(height: context.space.s4),
          const SectionLabel('On this phone'),
          if (!phoneAllows)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    !push.available
                        ? 'Phone notifications need Google Play services on this phone.'
                        : 'Phone notifications are off. Your inbox still gets every notice.',
                    style: context.type.body,
                  ),
                  if (push.available) ...[
                    SizedBox(height: context.space.s3),
                    AppButton(
                      label: 'Turn on notifications',
                      variant: AppButtonVariant.secondary,
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final p = await ref.read(pushControllerProvider.notifier).requestPermission();
                        if (p != PushPermission.granted) {
                          messenger.showSnackBar(const SnackBar(
                            content: Text('Allow notifications for AgriMind in your phone settings.'),
                          ));
                        }
                      },
                    ),
                  ],
                ],
              ),
            )
          else ...[
            if (prefs.value case final List<NotificationPreference> value)
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final p in value)
                      SwitchListTile(
                        title: Text(p.label),
                        subtitle: Text(
                            p.locked ? 'Always on' : (p.inApp || p.locked ? 'Notify this phone' : 'Off in the inbox')),
                        value: p.locked || (p.inApp && p.push),
                        onChanged: p.locked || !p.inApp
                            ? null
                            : (v) => ref.read(notificationPreferencesProvider.notifier).change(p.copyWith(push: v)),
                      ),
                  ],
                ),
              ),
            SizedBox(height: context.space.s4),
            const SectionLabel('Quiet hours'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (label, start, end) in quietHourChoices)
                    SheetOption(
                      title: label,
                      selected: user?.quietHoursStart == start && user?.quietHoursEnd == end,
                      onTap: () => _setQuietHours(context, ref, start, end),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.space.s2),
            Text(
              'Quiet hours hold back phone notifications, Pakistan time. Urgent alerts still come through; '
              'everything stays in your inbox.',
              style: context.type.caption.copyWith(color: context.colors.textTertiary),
            ),
            SizedBox(height: context.space.s4),
            AppButton(
              label: 'Send test notification',
              variant: AppButtonVariant.secondary,
              icon: AppIcons.send,
              expand: true,
              onPressed: () => _sendTest(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}
