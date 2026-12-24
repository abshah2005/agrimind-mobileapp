import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../data/notifications_repository.dart';
import '../models/app_notification.dart';

/// Notification preferences. A change shows at once and is saved in the background; if the
/// save fails, the list goes back to what the server has.
class NotificationPreferencesController extends AsyncNotifier<List<NotificationPreference>> {
  NotificationsRepository get _repo => ref.read(notificationsRepositoryProvider);

  @override
  Future<List<NotificationPreference>> build() async => (await _repo.preferences()).getOrThrow();

  Future<void> change(NotificationPreference changed) async {
    final current = state.value;
    if (current == null || changed.locked) return;
    final next = [for (final p in current) p.category == changed.category ? changed : p];
    state = AsyncData(next);
    final result = await _repo.savePreferences(next);
    if (!ref.mounted) return;
    switch (result) {
      case Success(:final data):
        state = AsyncData(data);
      case Failure():
        ref.invalidateSelf();
    }
  }
}

final notificationPreferencesProvider =
    AsyncNotifierProvider.autoDispose<NotificationPreferencesController, List<NotificationPreference>>(
  NotificationPreferencesController.new,
);
