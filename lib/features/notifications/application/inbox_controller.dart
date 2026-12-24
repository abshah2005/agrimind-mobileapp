import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../data/notifications_repository.dart';
import '../models/app_notification.dart';
import 'unread_count.dart';

@immutable
class InboxState {
  const InboxState({
    this.items = const [],
    this.unread = 0,
    this.nextCursor,
    this.loading = true,
    this.loadingMore = false,
    this.error,
    this.unreadOnly = false,
  });

  final List<AppNotification> items;
  final int unread;
  final String? nextCursor;

  /// The first page is loading (nothing to show yet).
  final bool loading;
  final bool loadingMore;
  final AppException? error;
  final bool unreadOnly;

  bool get hasMore => nextCursor != null;

  InboxState copyWith({
    List<AppNotification>? items,
    int? unread,
    String? nextCursor,
    bool clearCursor = false,
    bool? loading,
    bool? loadingMore,
    AppException? error,
    bool clearError = false,
    bool? unreadOnly,
  }) =>
      InboxState(
        items: items ?? this.items,
        unread: unread ?? this.unread,
        nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        error: clearError ? null : (error ?? this.error),
        unreadOnly: unreadOnly ?? this.unreadOnly,
      );
}

/// The inbox screen: newest first, older pages by cursor, All / Unread, mark read.
class InboxController extends Notifier<InboxState> {
  NotificationsRepository get _repo => ref.read(notificationsRepositoryProvider);

  @override
  InboxState build() {
    Future.microtask(refresh);
    return const InboxState();
  }

  /// First page again (pull to refresh, filter change, language change).
  Future<void> refresh() async {
    state = state.copyWith(loading: state.items.isEmpty, clearError: true);
    final result = await _repo.page(unreadOnly: state.unreadOnly);
    if (!ref.mounted) return;
    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          items: data.items,
          unread: data.unread,
          nextCursor: data.nextCursor,
          clearCursor: data.nextCursor == null,
          loading: false,
        );
        ref.read(unreadCountProvider.notifier).set(data.unread);
      case Failure(:final error):
        state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.loadingMore) return;
    state = state.copyWith(loadingMore: true);
    final result = await _repo.page(cursor: cursor, unreadOnly: state.unreadOnly);
    if (!ref.mounted) return;
    switch (result) {
      case Success(:final data):
        final seen = {for (final n in state.items) n.id};
        state = state.copyWith(
          items: [...state.items, ...data.items.where((n) => !seen.contains(n.id))],
          unread: data.unread,
          nextCursor: data.nextCursor,
          clearCursor: data.nextCursor == null,
          loadingMore: false,
        );
      case Failure(:final error):
        state = state.copyWith(loadingMore: false, error: error);
    }
  }

  Future<void> setUnreadOnly(bool unreadOnly) async {
    if (unreadOnly == state.unreadOnly) return;
    state = InboxState(unreadOnly: unreadOnly, unread: state.unread);
    await refresh();
  }

  /// Shows it read at once; the backend confirms in the background.
  Future<void> markRead(int id) async {
    final i = state.items.indexWhere((n) => n.id == id);
    if (i >= 0 && !state.items[i].isRead) {
      final items = [...state.items]..[i] = state.items[i].markedRead(DateTime.now().toUtc());
      state = state.copyWith(items: items, unread: state.unread - 1);
      ref.read(unreadCountProvider.notifier).set(state.unread);
    }
    await _repo.markRead(id);
  }

  Future<void> markAllRead() async {
    final now = DateTime.now().toUtc();
    state = state.copyWith(items: [for (final n in state.items) n.markedRead(now)], unread: 0);
    ref.read(unreadCountProvider.notifier).set(0);
    await _repo.markAllRead();
    if (ref.mounted && state.unreadOnly) await refresh();
  }
}

final inboxProvider = NotifierProvider.autoDispose<InboxController, InboxState>(InboxController.new);
