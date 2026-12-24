import '../../../../core/network/json.dart';

/// Wire format of `NotificationOut`.
class NotificationDto {
  const NotificationDto({
    required this.id,
    required this.category,
    required this.kind,
    required this.severity,
    required this.title,
    required this.body,
    required this.screen,
    required this.createdAt,
    this.linkFieldId,
    this.linkCrop,
    this.fieldId,
    this.readAt,
  });

  factory NotificationDto.fromJson(Json json) {
    final link = json.objOrNull('link') ?? const <String, dynamic>{};
    return NotificationDto(
      id: json.integer('id'),
      category: json.strOrNull('category') ?? 'announcement',
      kind: json.strOrNull('kind') ?? '',
      severity: json.strOrNull('severity') ?? 'info',
      title: json.str('title'),
      body: json.strOrNull('body') ?? '',
      screen: link.strOrNull('screen') ?? 'notifications',
      linkFieldId: link.intOrNull('field_id'),
      linkCrop: link.strOrNull('crop'),
      createdAt: json.dateTime('created_at'),
      fieldId: json.intOrNull('field_id'),
      readAt: json.dateTimeOrNull('read_at'),
    );
  }

  final int id;
  final String category;
  final String kind;
  final String severity;
  final String title;
  final String body;
  final String screen;
  final int? linkFieldId;
  final String? linkCrop;
  final DateTime createdAt;
  final int? fieldId;
  final DateTime? readAt;
}

/// Wire format of `NotificationPreferenceOut`.
class NotificationPreferenceDto {
  const NotificationPreferenceDto({
    required this.category,
    required this.label,
    required this.locked,
    required this.inApp,
    required this.push,
  });

  factory NotificationPreferenceDto.fromJson(Json json) => NotificationPreferenceDto(
        category: json.str('category'),
        label: json.strOrNull('label') ?? json.str('category'),
        locked: json.boolOrNull('locked') ?? false,
        inApp: json.boolOrNull('in_app') ?? true,
        push: json.boolOrNull('push') ?? true,
      );

  final String category;
  final String label;
  final bool locked;
  final bool inApp;
  final bool push;
}
