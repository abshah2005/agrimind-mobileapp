import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/tokens.dart';
import '../../../core/prefs/local_prefs.dart';
import '../../../core/ui/ui.dart';
import '../../../core/format/fmt.dart';
import '../../assistant/assistant.dart';
import '../../auth/auth.dart';
import '../../fields/fields.dart';
import '../../notifications/notifications.dart';
import '../../quota/quota.dart';
import '../more_routes.dart';
import 'widgets/menu_row.dart';
import 'widgets/profile_card.dart';

/// More tab (design: M-More): profile, farm links, app settings, sign out.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppSheet<bool>(
      context: context,
      title: 'Sign out of AgriMind?',
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s2, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your fields keep running. Automatic irrigation continues while you are signed out.',
              style: context.type.body.copyWith(color: context.colors.textSecondary),
            ),
            SizedBox(height: context.space.s6),
            AppButton(
                label: 'Sign out',
                variant: AppButtonVariant.danger,
                expand: true,
                onPressed: () => Navigator.of(context).pop(true)),
            SizedBox(height: context.space.s2),
            AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
    if (confirmed ?? false) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final field = ref.watch(selectedFieldProvider).value;
    final quota = ref.watch(myQuotaProvider).value;
    final themeMode = ref.watch(themeModeProvider);
    final platformDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDark = themeMode == ThemeMode.dark || (themeMode == ThemeMode.system && platformDark);

    return AppScreen(
      title: 'More',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (user != null)
            ProfileCard(name: user.name, initials: user.initials, detail: user.shortAddress ?? user.username),
          SizedBox(height: context.space.s4),
          if (user?.isFarmer ?? false) ...[
            const SectionLabel('Farm'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  MenuRow(
                    icon: AppIcons.field,
                    title: 'My field',
                    subtitle: field?.name ?? 'No field yet',
                    showChevron: true,
                    onTap: field == null ? null : () => context.go(FieldsRoutes.myField),
                  ),
                  MenuRow(
                    icon: AppIcons.quota,
                    title: 'My quota',
                    subtitle: quota == null || !quota.isSet
                        ? 'Season water and fertilizer'
                        : '${Fmt.litres(quota.water.remaining)} water left',
                    showChevron: true,
                    onTap: () => context.go(QuotaRoutes.myQuota),
                  ),
                  MenuRow(
                    icon: AppIcons.assistant,
                    title: 'Assistant',
                    subtitle: 'Ask about your crop',
                    showChevron: true,
                    onTap: () => context.push(AssistantRoutes.chat),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.space.s4),
          ],
          if (!(user?.isFarmer ?? true)) ...[
            const SectionLabel('Department'),
            AppCard(
              padding: EdgeInsets.zero,
              child: MenuRow(
                icon: AppIcons.assistant,
                title: 'Assistant',
                subtitle: 'Read-only questions about farmers and fields',
                showChevron: true,
                onTap: () => context.push(AssistantRoutes.chat),
              ),
            ),
            SizedBox(height: context.space.s4),
          ],
          const SectionLabel('App'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuRow(
                  icon: AppIcons.theme,
                  title: 'Dark theme',
                  subtitle: themeMode == ThemeMode.system ? 'Follows your phone' : (isDark ? 'On' : 'Off'),
                  trailing: Switch(
                    value: isDark,
                    onChanged: (v) => ref.read(themeModeProvider.notifier).set(v ? ThemeMode.dark : ThemeMode.light),
                  ),
                  onTap: () => ref.read(themeModeProvider.notifier).set(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
                if (themeMode != ThemeMode.system)
                  MenuRow(
                    icon: AppIcons.refresh,
                    title: 'Follow my phone',
                    subtitle: 'Use the phone\'s light or dark setting',
                    onTap: () => ref.read(themeModeProvider.notifier).set(ThemeMode.system),
                  ),
                MenuRow(
                  icon: AppIcons.bell,
                  title: 'Notifications',
                  subtitle: 'Language and which alerts you get',
                  onTap: () => context.go(NotificationsRoutes.settings),
                  showChevron: true,
                ),
                MenuRow(
                  icon: Icons.devices_rounded,
                  title: 'Signed-in devices',
                  subtitle: 'Sign out a lost phone',
                  onTap: () => context.go(AuthRoutes.devices),
                  showChevron: true,
                ),
                MenuRow(
                  icon: AppIcons.lock,
                  title: 'Change password',
                  subtitle: 'Signs out your other phones',
                  onTap: () => context.go(MoreRoutes.password),
                  showChevron: true,
                ),
              ],
            ),
          ),
          SizedBox(height: context.space.s6),
          AppButton(
            label: 'Sign out',
            icon: AppIcons.signOut,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: () => _confirmSignOut(context, ref),
          ),
          SizedBox(height: context.space.s4),
          Text(
            'AgriMind · University of South Asia, Lahore',
            textAlign: TextAlign.center,
            style: context.type.caption.copyWith(color: context.colors.textTertiary),
          ),
        ],
      ),
    );
  }
}
