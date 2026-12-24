import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/error/result.dart';
import '../../../core/ui/ui.dart';
import '../../auth/auth.dart';
import '../application/inbox_controller.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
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
        ],
      ),
    );
  }
}
