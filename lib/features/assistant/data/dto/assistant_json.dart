import '../../../../core/network/json.dart';
import '../../models/assistant_models.dart';

/// Wire format of the assistant API (`ChatOut`, `AssistantActionOut`, `ConversationOut`,
/// `ChatStreamEvent`) read straight into the models: these payloads are display-only, so a
/// separate DTO layer would only copy fields.
abstract final class AssistantJson {
  static AssistantAction action(Json j) {
    final params = j.objOrNull('params');
    final result = j.objOrNull('result');
    return AssistantAction(
      id: j.str('action_id'),
      kind: ActionKind.parse(j.str('kind')),
      status: ActionStatus.parse(j.str('status')),
      summary: j.strOrNull('summary') ?? '',
      fieldId: j.integer('field_id'),
      expiresAt: j.dateTime('expires_at'),
      adviceSaysNoIrrigation: params?['advice_irrigate'] == false,
      outcome: result?.strOrNull('outcome'),
      outcomeReason: result?.strOrNull('reason'),
      outcomeLitres: result?.intOrNull('litres'),
    );
  }

  static ChatReply reply(Json j) {
    final action = j.objOrNull('pending_action');
    return ChatReply(
      conversationId: j.str('conversation_id'),
      text: j.strOrNull('reply') ?? '',
      traceId: j.integer('trace_id'),
      isAi: j.strOrNull('mode') == 'ai',
      provider: j.strOrNull('provider'),
      note: j.strOrNull('note'),
      toolsUsed: [for (final t in (j['tools_used'] as List<dynamic>? ?? const [])) t as String],
      sources: [
        for (final s in j.objList('sources'))
          ChatSource(
            n: s.integer('n'),
            title: s.strOrNull('title') ?? '',
            publisher: s.strOrNull('publisher') ?? '',
            page: s.intOrNull('page'),
            url: s.strOrNull('url'),
          ),
      ],
      action: action == null ? null : AssistantJson.action(action),
    );
  }

  static ConversationSummary summary(Json j) => ConversationSummary(
        id: j.str('id'),
        title: j.strOrNull('title') ?? 'Conversation',
        updatedAt: j.dateTime('updated_at'),
        fieldId: j.intOrNull('field_id'),
      );

  static Conversation conversation(Json j) => Conversation(
        id: j.str('id'),
        title: j.strOrNull('title') ?? 'Conversation',
        fieldId: j.intOrNull('field_id'),
        messages: [
          for (final m in j.objList('messages'))
            ChatMessage(
              speaker: m.str('role') == 'user' ? Speaker.me : Speaker.assistant,
              text: m.strOrNull('content') ?? '',
              traceId: m.intOrNull('trace_id'),
              actionId: m.strOrNull('action_id'),
            ),
        ],
      );

  /// One SSE message. Unknown event types return null (forward compatible).
  static ChatStreamEvent? event(String type, Json j) => switch (type) {
        'start' => StreamStarted(conversationId: j.str('conversation_id'), fieldId: j.intOrNull('field_id')),
        'tool' => StreamTool(j.strOrNull('name') ?? ''),
        'delta' => StreamDelta(j.strOrNull('text') ?? ''),
        'reset' => const StreamReset(),
        'done' => StreamDone(reply(j.obj('reply'))),
        'error' => StreamFailed(
            message: j.objOrNull('error')?.strOrNull('message') ?? 'The assistant could not answer.',
            code: j.objOrNull('error')?.strOrNull('code'),
            messageUr: j.objOrNull('error')?.strOrNull('message_ur'),
          ),
        _ => null,
      };
}
