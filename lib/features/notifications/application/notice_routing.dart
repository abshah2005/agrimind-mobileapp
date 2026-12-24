import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../fields/fields.dart';
import '../../more/more.dart';
import '../../prices/prices.dart';
import '../../pump/pump.dart';
import '../../quota/quota.dart';
import '../data/notifications_repository.dart';
import '../models/app_notification.dart';
import '../notifications_routes.dart';
import 'unread_count.dart';

/// Where a notice opens (note 0003, step 4). Pure, so it is unit-tested.
String noticeLocation(NoticeLink link) => switch (link.screen) {
      NoticeScreen.field => FieldsRoutes.myField,
      NoticeScreen.pump => PumpRoutes.root,
      NoticeScreen.quota => QuotaRoutes.myQuota,
      NoticeScreen.prices => PricesRoutes.root,
      NoticeScreen.account => MoreRoutes.root,
      NoticeScreen.notifications => NotificationsRoutes.inbox,
    };

/// Opens a notice from the inbox or from a phone notification: marks it read, selects its
/// field or crop so the target screen shows the right one, then navigates with [go].
/// [read] is `ref.read` of a [Ref] or WidgetRef; the caller owns navigation.
Future<void> openNotice({
  required T Function<T>(ProviderListenable<T>) read,
  required void Function(String location) go,
  required NoticeLink link,
  int? notificationId,
}) async {
  final fieldId = link.fieldId;
  if (fieldId != null && (link.screen == NoticeScreen.field || link.screen == NoticeScreen.pump)) {
    await read(selectedFieldIdProvider.notifier).select(fieldId);
  }
  final crop = link.crop;
  if (link.screen == NoticeScreen.prices) {
    crop == null ? read(pickedCropProvider.notifier).followField() : read(pickedCropProvider.notifier).select(crop);
  }
  go(noticeLocation(link));
  if (notificationId != null) {
    await read(notificationsRepositoryProvider).markRead(notificationId);
    await read(unreadCountProvider.notifier).refresh();
  }
}
