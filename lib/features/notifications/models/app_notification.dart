import 'package:flutter/foundation.dart';

enum NoticeSeverity {
  info,
  good,
  warn,
  bad;

  static NoticeSeverity parse(String raw) =>
      NoticeSeverity.values.firstWhere((s) => s.name == raw, orElse: () => NoticeSeverity.info);
}

/// Where a tap on a notice goes (`link.screen` in the inbox, `data.screen` in a push).
enum NoticeScreen {
  field,
  pump,
  quota,
  prices,
  account,
  notifications;

  static NoticeScreen parse(String? raw) =>
      NoticeScreen.values.firstWhere((s) => s.name == raw, orElse: () => NoticeScreen.notifications);
}

@immutable
class NoticeLink {
  const NoticeLink({required this.screen, this.fieldId, this.crop});

  final NoticeScreen screen;
  final int? fieldId;

  /// Catalogue key for the prices screen ("Cabbage").
  final String? crop;
}

/// One notice from the backend's inbox (ADR-0021). [title] and [body] are already in the
/// user's language: shown exactly as sent.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.category,
    required this.kind,
    required this.severity,
    required this.title,
    required this.body,
    required this.link,
    required this.createdAt,
    this.fieldId,
    this.readAt,
  });

  final int id;

  /// pump, irrigation, device, weather, quota, ledger, market, account, announcement.
  final String category;

  /// For the icon only ("pump.finished", "device.offline").
  final String kind;
  final NoticeSeverity severity;
  final String title;
  final String body;
  final NoticeLink link;
  final DateTime createdAt;
  final int? fieldId;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  AppNotification markedRead(DateTime at) => AppNotification(
        id: id,
        category: category,
        kind: kind,
        severity: severity,
        title: title,
        body: body,
        link: link,
        createdAt: createdAt,
        fieldId: fieldId,
        readAt: readAt ?? at,
      );
}

@immutable
class NotificationPage {
  const NotificationPage({required this.items, required this.unread, this.nextCursor});

  final List<AppNotification> items;
  final int unread;

  /// Null on the last page.
  final String? nextCursor;
}

/// Whether a category shows in the inbox and pushes to the phone. [locked] categories
/// (account, announcement) always stay on.
@immutable
class NotificationPreference {
  const NotificationPreference({
    required this.category,
    required this.label,
    required this.locked,
    required this.inApp,
    required this.push,
  });

  final String category;
  final String label;
  final bool locked;
  final bool inApp;
  final bool push;

  NotificationPreference copyWith({bool? inApp, bool? push}) => NotificationPreference(
        category: category,
        label: label,
        locked: locked,
        inApp: inApp ?? this.inApp,
        // Push needs the category on in the app.
        push: (inApp ?? this.inApp) && (push ?? this.push),
      );
}
