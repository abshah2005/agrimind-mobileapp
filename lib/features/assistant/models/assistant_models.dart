import 'package:flutter/foundation.dart';

enum ActionKind {
  pumpStart,
  pumpStop;

  static ActionKind parse(String raw) => raw == 'pump_stop' ? ActionKind.pumpStop : ActionKind.pumpStart;
}

enum ActionStatus {
  pending,
  confirmed,
  cancelled,
  expired,
  failed;

  static ActionStatus parse(String raw) =>
      ActionStatus.values.firstWhere((s) => s.name == raw, orElse: () => ActionStatus.failed);
}

/// A change the assistant proposed (start or stop a pump). Nothing happens until the farmer
/// confirms; the backend checks safety and quota again on confirm (backend ADR-0017).
@immutable
class AssistantAction {
  const AssistantAction({
    required this.id,
    required this.kind,
    required this.status,
    required this.summary,
    required this.fieldId,
    required this.expiresAt,
    this.adviceSaysNoIrrigation = false,
    this.outcome,
    this.outcomeReason,
    this.outcomeLitres,
  });

  final String id;
  final ActionKind kind;
  final ActionStatus status;
  final String summary;
  final int fieldId;
  final DateTime expiresAt;

  /// The proposal goes against today's advice (start while the advice says no irrigation).
  final bool adviceSaysNoIrrigation;

  /// After confirm: started, not_started, stopping, stopped, failed, withdrawn, ...
  final String? outcome;
  final String? outcomeReason;
  final int? outcomeLitres;

  bool isOpenAt(DateTime now) => status == ActionStatus.pending && now.isBefore(expiresAt);
}

/// A knowledge-base passage a reply cites as [n].
@immutable
class ChatSource {
  const ChatSource({required this.n, required this.title, required this.publisher, this.page, this.url});

  final int n;
  final String title;
  final String publisher;
  final int? page;
  final String? url;
}

/// The final reply of a turn (POST /chat, or the `done` event of the stream).
@immutable
class ChatReply {
  const ChatReply({
    required this.conversationId,
    required this.text,
    required this.traceId,
    required this.isAi,
    this.provider,
    this.note,
    this.toolsUsed = const [],
    this.sources = const [],
    this.action,
  });

  final String conversationId;
  final String text;
  final int traceId;

  /// true = an LLM answer from tool facts; false = the rule-based fallback.
  final bool isAi;
  final String? provider;
  final String? note;
  final List<String> toolsUsed;
  final List<ChatSource> sources;
  final AssistantAction? action;
}

enum Speaker { me, assistant }

/// One message as stored in a conversation.
@immutable
class ChatMessage {
  const ChatMessage({required this.speaker, required this.text, this.traceId, this.actionId});

  final Speaker speaker;
  final String text;
  final int? traceId;
  final String? actionId;
}

@immutable
class ConversationSummary {
  const ConversationSummary({required this.id, required this.title, required this.updatedAt, this.fieldId});

  final String id;
  final String title;
  final DateTime updatedAt;
  final int? fieldId;
}

@immutable
class Conversation {
  const Conversation({required this.id, required this.title, required this.messages, this.fieldId});

  final String id;
  final String title;
  final int? fieldId;
  final List<ChatMessage> messages;
}

/// One event of POST /chat/stream.
@immutable
sealed class ChatStreamEvent {
  const ChatStreamEvent();
}

final class StreamStarted extends ChatStreamEvent {
  const StreamStarted({required this.conversationId, this.fieldId});
  final String conversationId;
  final int? fieldId;
}

/// The assistant is using a tool ("Checking weather forecast…").
final class StreamTool extends ChatStreamEvent {
  const StreamTool(this.name);
  final String name;
}

final class StreamDelta extends ChatStreamEvent {
  const StreamDelta(this.text);
  final String text;
}

/// Throw away the text so far (the model is starting its answer again).
final class StreamReset extends ChatStreamEvent {
  const StreamReset();
}

final class StreamDone extends ChatStreamEvent {
  const StreamDone(this.reply);
  final ChatReply reply;
}

final class StreamFailed extends ChatStreamEvent {
  const StreamFailed({required this.message, this.code, this.messageUr});
  final String message;
  final String? code;
  final String? messageUr;
}
