import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/error/result.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../data/auth_repository.dart';
import '../../models/device_session.dart';

final deviceSessionsProvider = FutureProvider.autoDispose<List<DeviceSession>>((ref) async {
  return (await ref.watch(authRepositoryProvider).sessions()).getOrThrow();
});

/// Signed-in devices (More → Signed-in devices): this phone and every other session, with a way
/// to sign out a lost phone or all others.
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  Future<void> _confirm(BuildContext context, WidgetRef ref, {DeviceSession? one}) async {
    final ok = await showAppSheet<bool>(
      context: context,
      title: one == null ? 'Sign out every other device?' : 'Sign out ${one.label}?',
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              one == null
                  ? 'This phone stays signed in. Everywhere else, AgriMind asks for the password again.'
                  : 'That device has to sign in again to use AgriMind. Its phone notifications stop.',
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
    if (!(ok ?? false) || !context.mounted) return;
    final repo = ref.read(authRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final String message;
    if (one == null) {
      message = switch (await repo.revokeOtherSessions()) {
        Success(:final data) => data == 1 ? '1 device signed out' : '$data devices signed out',
        Failure(:final error) => error.message,
      };
    } else {
      message = switch (await repo.revokeSession(one.id)) {
        Success() => '${one.label} signed out',
        Failure(:final error) => error.message,
      };
    }
    ref.invalidate(deviceSessionsProvider);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(deviceSessionsProvider);
    return AppScreen(
      title: 'Signed-in devices',
      showBack: true,
      onRefresh: () async => ref.invalidate(deviceSessionsProvider),
      body: switch (sessions) {
        AsyncValue(:final List<DeviceSession> value) => CardStack(
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final s in value)
                      ListTile(
                        leading: Icon(s.isMobile ? Icons.phone_android_rounded : Icons.laptop_rounded),
                        title: Text(s.isCurrent ? '${s.label} · this phone' : s.label),
                        subtitle: Text(
                          'Last used ${PkTime.dayTime(s.lastUsedAt)}${s.receivesPush ? ' · gets notifications' : ''}',
                        ),
                        trailing: s.isCurrent
                            ? null
                            : IconButton(
                                tooltip: 'Sign out ${s.label}',
                                icon: Icon(AppIcons.signOut, color: context.colors.danger.fg),
                                onPressed: () => _confirm(context, ref, one: s),
                              ),
                      ),
                  ],
                ),
              ),
              if (value.where((s) => !s.isCurrent).isNotEmpty)
                AppButton(
                  label: 'Sign out every other device',
                  variant: AppButtonVariant.secondary,
                  expand: true,
                  onPressed: () => _confirm(context, ref),
                ),
            ],
          ),
        AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(deviceSessionsProvider)),
        _ => const SkeletonList(count: 2, itemHeight: 72),
      },
    );
  }
}
