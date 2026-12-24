import 'package:flutter/foundation.dart';

import 'app_notification.dart';

/// A phone notification from the backend (ADR-0022). The title and body are the inbox notice's,
/// already in the user's language; `data` says which notice and where a tap goes.
@immutable
class PushMessage {
  const PushMessage({required this.link, required this.severity, this.notificationId, this.title, this.body});

  /// Reads FCM `data` (all values are strings) and the `notification` title and body.
  factory PushMessage.fromData(Map<String, dynamic> data, {String? title, String? body}) {
    String? str(String k) {
      final v = data[k];
      return v == null || '$v'.isEmpty ? null : '$v';
    }

    return PushMessage(
      notificationId: int.tryParse(str('notification_id') ?? ''),
      title: title,
      body: body,
      severity: NoticeSeverity.parse(str('severity') ?? 'info'),
      link: NoticeLink(
        screen: NoticeScreen.parse(str('screen')),
        fieldId: int.tryParse(str('field_id') ?? ''),
        crop: str('crop'),
      ),
    );
  }

  final int? notificationId;
  final String? title;
  final String? body;
  final NoticeSeverity severity;
  final NoticeLink link;
}

/// Whether the phone lets AgriMind show notifications (Android 13+ asks; older phones allow).
enum PushPermission {
  /// Not asked yet.
  notDetermined,
  granted,
  denied,
}
