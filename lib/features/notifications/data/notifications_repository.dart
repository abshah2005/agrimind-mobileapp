import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/app_notification.dart';
import 'dto/notification_dto.dart';
import 'mappers/notification_mapper.dart';

/// The backend's notification inbox (ADR-0021). Texts arrive rendered in the user's language.
class NotificationsRepository {
  NotificationsRepository(this._dio);

  final Dio _dio;

  /// One page, newest first. Pass the previous page's `nextCursor` for older notices.
  Future<Result<NotificationPage>> page({String? cursor, int limit = 30, bool unreadOnly = false}) =>
      guardRequest(() async {
        final res = await _dio.get<Object?>('/notifications', queryParameters: {
          'limit': limit,
          if (cursor != null) 'cursor': cursor,
          if (unreadOnly) 'unread_only': true,
        });
        final json = asJson(res.data);
        return NotificationPage(
          items: [for (final n in json.objList('items')) NotificationDto.fromJson(n).toModel()],
          unread: json.intOrNull('unread') ?? 0,
          nextCursor: json.strOrNull('next_cursor'),
        );
      });

  Future<Result<int>> unreadCount() => guardRequest(() async {
        final res = await _dio.get<Object?>('/notifications/unread-count');
        return asJson(res.data).intOrNull('unread') ?? 0;
      });

  Future<Result<AppNotification>> markRead(int id) => guardRequest(() async {
        final res = await _dio.post<Object?>('/notifications/$id/read');
        return NotificationDto.fromJson(asJson(res.data)).toModel();
      });

  /// Returns how many were marked.
  Future<Result<int>> markAllRead() => guardRequest(() async {
        final res = await _dio.post<Object?>('/notifications/read-all');
        return asJson(res.data).intOrNull('updated') ?? 0;
      });

  Future<Result<List<NotificationPreference>>> preferences() => guardRequest(() async {
        final res = await _dio.get<Object?>('/notifications/preferences');
        return [for (final p in asJson(res.data).objList('items')) NotificationPreferenceDto.fromJson(p).toModel()];
      });

  Future<Result<List<NotificationPreference>>> savePreferences(List<NotificationPreference> items) =>
      guardRequest(() async {
        final res = await _dio.put<Object?>('/notifications/preferences', data: {
          'items': [
            for (final p in items) {'category': p.category, 'in_app': p.inApp, 'push': p.push},
          ],
        });
        return [for (final p in asJson(res.data).objList('items')) NotificationPreferenceDto.fromJson(p).toModel()];
      });
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(dioProvider)),
);
