import '../../models/app_notification.dart';
import '../dto/notification_dto.dart';

extension NotificationDtoMapper on NotificationDto {
  AppNotification toModel() => AppNotification(
        id: id,
        category: category,
        kind: kind,
        severity: NoticeSeverity.parse(severity),
        title: title,
        body: body,
        link: NoticeLink(screen: NoticeScreen.parse(screen), fieldId: linkFieldId ?? fieldId, crop: linkCrop),
        createdAt: createdAt,
        fieldId: fieldId,
        readAt: readAt,
      );
}

extension NotificationPreferenceDtoMapper on NotificationPreferenceDto {
  NotificationPreference toModel() =>
      NotificationPreference(category: category, label: label, locked: locked, inApp: inApp, push: push);
}
