import 'package:agrimind/core/time/day_key.dart';
import 'package:agrimind/features/auth/auth.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/more/more.dart';
import 'package:agrimind/features/notifications/data/dto/notification_dto.dart';
import 'package:agrimind/features/notifications/data/mappers/notification_mapper.dart';
import 'package:agrimind/features/notifications/notifications.dart';
import 'package:agrimind/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:agrimind/features/pump/pump.dart';
import 'package:agrimind/features/quota/quota.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notice DTO with its link', () {
    final n = NotificationDto.fromJson({
      'id': 42,
      'category': 'pump',
      'kind': 'pump.finished',
      'severity': 'good',
      'title': 'Raiwind Road Cabbage ki aabpashi mukammal',
      'body': '404,686 litre pani diya gaya.',
      'field_id': 11,
      'link': {'screen': 'pump', 'field_id': 11},
      'created_at': '2026-12-24T10:02:11Z',
      'read_at': null,
    }).toModel();
    expect(n.severity, NoticeSeverity.good);
    expect(n.link.screen, NoticeScreen.pump);
    expect(n.link.fieldId, 11);
    expect(n.isRead, isFalse);
  });

  test('unknown screens and severities fall back safely', () {
    expect(NoticeScreen.parse('something_new'), NoticeScreen.notifications);
    expect(NoticeSeverity.parse('critical'), NoticeSeverity.info);
  });

  test('where a notice opens', () {
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.field)), FieldsRoutes.myField);
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.pump)), PumpRoutes.root);
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.quota)), QuotaRoutes.myQuota);
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.prices)), PricesRoutes.root);
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.account)), MoreRoutes.root);
    expect(noticeLocation(const NoticeLink(screen: NoticeScreen.notifications)), NotificationsRoutes.inbox);
  });

  test('notice time: today, yesterday, older', () {
    final today = DayKey.parse('2026-12-24');
    expect(noticeTime(DateTime.utc(2026, 12, 24, 5, 2), today), '10:02');
    expect(noticeTime(DateTime.utc(2026, 12, 23, 5), today), 'Yesterday');
    expect(noticeTime(DateTime.utc(2026, 12, 10, 5), today), '10 Dec');
  });

  test('language: farmers default to Roman Urdu; Urdu reads right to left', () {
    expect(AppLanguage.parse(null), AppLanguage.romanUrdu);
    expect(AppLanguage.parse('ur').isRtl, isTrue);
    expect(AppLanguage.parse('en').code, 'en');
  });

  test('push needs the category on in the app', () {
    const p = NotificationPreference(category: 'pump', label: 'Pump', locked: false, inApp: true, push: true);
    expect(p.copyWith(inApp: false).push, isFalse);
  });
}
