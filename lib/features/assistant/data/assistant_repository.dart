import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/api_error_mapper.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/assistant_models.dart';
import 'dto/assistant_json.dart';
import 'sse.dart';

/// The AgriMind assistant (backend ADR-0017): questions, conversations, feedback, and the pump
/// proposals it makes, which only run after the farmer confirms.
class AssistantRepository {
  AssistantRepository(this._dio);

  final Dio _dio;

  /// No bytes for this long means the stream is dead (the backend pings every 15 s).
  static const Duration idleTimeout = Duration(seconds: 45);

  /// Asks a question and yields the reply as it is written: start, tool / delta / reset, then
  /// done or failed. Transport and HTTP errors are thrown into the stream as [AppException].
  Stream<ChatStreamEvent> ask({
    required String message,
    String? conversationId,
    int? fieldId,
    CancelToken? cancelToken,
  }) async* {
    final Response<ResponseBody> res;
    try {
      res = await _dio.post<ResponseBody>(
        '/chat/stream',
        data: {
          'message': message,
          if (conversationId != null) 'conversation_id': conversationId,
          if (fieldId != null) 'field_id': fieldId,
        },
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: idleTimeout,
          headers: const {'Accept': 'text/event-stream'},
        ),
      );
    } on DioException catch (e) {
      throw await _mapStreamError(e);
    }
    try {
      await for (final m in parseSse(res.data!.stream)) {
        final event = AssistantJson.event(m.event, asJson(jsonDecode(m.data)));
        if (event != null) yield event;
      }
    } on DioException catch (e) {
      throw ApiErrorMapper.fromDio(e);
    } on FormatException {
      throw const UnknownException('The assistant sent something we could not read.');
    }
  }

  /// A streamed request's error body is itself a stream: read it so the backend message survives.
  Future<AppException> _mapStreamError(DioException e) async {
    final body = e.response?.data;
    if (e.type == DioExceptionType.badResponse && body is ResponseBody) {
      try {
        final text = await utf8.decoder.bind(body.stream.cast<List<int>>()).join();
        return ApiErrorMapper.fromResponse(e.response?.statusCode, text.isEmpty ? null : jsonDecode(text));
      } catch (_) {
        return ApiErrorMapper.fromResponse(e.response?.statusCode, null);
      }
    }
    return ApiErrorMapper.fromDio(e);
  }

  Future<Result<List<ConversationSummary>>> conversations() => guardRequest(() async {
        final res = await _dio.get<Object?>('/chat/conversations');
        return [for (final c in asJson(res.data).objList('items')) AssistantJson.summary(c)];
      });

  Future<Result<Conversation>> conversation(String id) => guardRequest(() async {
        final res = await _dio.get<Object?>('/chat/conversations/$id');
        return AssistantJson.conversation(asJson(res.data));
      });

  /// 1 = helpful, -1 = not helpful.
  Future<Result<void>> feedback(int traceId, int value) => guardRequest(() async {
        await _dio.post<Object?>('/chat/replies/$traceId/feedback', data: {'value': value});
      });

  Future<Result<AssistantAction>> action(String id) => guardRequest(() async {
        final res = await _dio.get<Object?>('/assistant/actions/$id');
        return AssistantJson.action(asJson(res.data));
      });

  Future<Result<AssistantAction>> confirm(String id) => guardRequest(() async {
        final res = await _dio.post<Object?>('/assistant/actions/$id/confirm');
        return AssistantJson.action(asJson(res.data));
      });

  Future<Result<AssistantAction>> cancel(String id) => guardRequest(() async {
        final res = await _dio.post<Object?>('/assistant/actions/$id/cancel');
        return AssistantJson.action(asJson(res.data));
      });
}

final assistantRepositoryProvider = Provider<AssistantRepository>((ref) => AssistantRepository(ref.watch(dioProvider)));
