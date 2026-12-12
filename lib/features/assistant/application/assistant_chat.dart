import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../../auth/auth.dart';
import '../../fields/fields.dart';
import '../../pump/pump.dart';
import '../data/assistant_repository.dart';
import '../models/assistant_models.dart';

enum RunStatus { streaming, failed }

/// The question being answered now: the reply text so far and the tool in use.
@immutable
class ChatRun {
  const ChatRun({required this.question, this.text = '', this.tool, this.status = RunStatus.streaming, this.error});

  final String question;
  final String text;
  final String? tool;
  final RunStatus status;
  final AppException? error;

  ChatRun copyWith({String? text, String? tool, bool clearTool = false, RunStatus? status, AppException? error}) =>
      ChatRun(
        question: question,
        text: text ?? this.text,
        tool: clearTool ? null : (tool ?? this.tool),
        status: status ?? this.status,
        error: error ?? this.error,
      );
}

/// Everything the chat screen shows.
@immutable
class ChatState {
  const ChatState({
    this.conversationId,
    this.title,
    this.fieldId,
    this.messages = const [],
    this.run,
    this.loading = false,
    this.loadError,
    this.replies = const {},
    this.actions = const {},
    this.feedback = const {},
    this.resolving = const {},
  });

  /// null = a new conversation (gets its id from the first stream event).
  final String? conversationId;
  final String? title;

  /// The field the conversation is about (a conversation keeps the field it started on).
  final int? fieldId;
  final List<ChatMessage> messages;
  final ChatRun? run;
  final bool loading;
  final AppException? loadError;

  /// Reply details the backend does not store with a conversation (tools, mode, sources), by trace id.
  final Map<int, ChatReply> replies;

  /// Proposals shown in the chat, by action id (updated on confirm / cancel).
  final Map<String, AssistantAction> actions;

  /// Feedback given this session, by trace id (1 / -1).
  final Map<int, int> feedback;

  /// Proposals being confirmed or cancelled right now.
  final Set<String> resolving;

  bool get replying => run?.status == RunStatus.streaming;
  bool get isEmpty => messages.isEmpty && run == null && !loading;

  ChatState copyWith({
    String? conversationId,
    String? title,
    int? fieldId,
    List<ChatMessage>? messages,
    ChatRun? run,
    bool clearRun = false,
    bool? loading,
    AppException? loadError,
    bool clearLoadError = false,
    Map<int, ChatReply>? replies,
    Map<String, AssistantAction>? actions,
    Map<int, int>? feedback,
    Set<String>? resolving,
  }) =>
      ChatState(
        conversationId: conversationId ?? this.conversationId,
        title: title ?? this.title,
        fieldId: fieldId ?? this.fieldId,
        messages: messages ?? this.messages,
        run: clearRun ? null : (run ?? this.run),
        loading: loading ?? this.loading,
        loadError: clearLoadError ? null : (loadError ?? this.loadError),
        replies: replies ?? this.replies,
        actions: actions ?? this.actions,
        feedback: feedback ?? this.feedback,
        resolving: resolving ?? this.resolving,
      );
}

/// The assistant chat for the whole signed-in session. A reply keeps streaming when the farmer
/// leaves the screen; signing out (a different user) cancels it and clears the chat.
class AssistantChatController extends Notifier<ChatState> {
  CancelToken? _cancel;
  StreamSubscription<ChatStreamEvent>? _sub;
  bool _ended = false;

  AssistantRepository get _repo => ref.read(assistantRepositoryProvider);

  @override
  ChatState build() {
    ref.watch(currentUserProvider.select((u) => u?.username));
    ref.onDispose(_stop);
    return const ChatState();
  }

  void _stop() {
    _sub?.cancel();
    _cancel?.cancel();
    _sub = null;
    _cancel = null;
  }

  /// Start a new conversation (about the currently selected field).
  void newConversation() {
    if (state.replying) return;
    state = ChatState(replies: state.replies, actions: state.actions, feedback: state.feedback);
  }

  Future<void> open(ConversationSummary c) async {
    if (state.replying && c.id != state.conversationId) return;
    state = ChatState(
      conversationId: c.id,
      title: c.title,
      fieldId: c.fieldId,
      loading: true,
      replies: state.replies,
      actions: state.actions,
      feedback: state.feedback,
    );
    await _load(c.id);
  }

  Future<void> reload() async {
    final id = state.conversationId;
    if (id != null) await _load(id);
  }

  Future<void> _load(String id) async {
    state = state.copyWith(loading: true, clearLoadError: true);
    final result = await _repo.conversation(id);
    if (!ref.mounted || state.conversationId != id) return;
    switch (result) {
      case Success(:final data):
        state = state.copyWith(messages: data.messages, title: data.title, fieldId: data.fieldId, loading: false);
        for (final m in data.messages) {
          final actionId = m.actionId;
          if (actionId != null && !state.actions.containsKey(actionId)) unawaited(_fetchAction(actionId));
        }
      case Failure(:final error):
        state = state.copyWith(loading: false, loadError: error);
    }
  }

  Future<void> _fetchAction(String id) async {
    final result = await _repo.action(id);
    if (!ref.mounted) return;
    if (result case Success(:final data)) state = state.copyWith(actions: {...state.actions, id: data});
  }

  /// Ask a question. A new conversation is about the selected field; an existing one keeps its own.
  void ask(String question) {
    final message = question.trim();
    if (message.isEmpty || state.replying) return;
    final user = ref.read(currentUserProvider);
    final fieldId = user?.isFarmer ?? false ? (state.fieldId ?? ref.read(selectedFieldProvider).value?.id) : null;
    state = state.copyWith(run: ChatRun(question: message), fieldId: fieldId);
    _ended = false;
    _cancel = CancelToken();
    _sub = _repo
        .ask(message: message, conversationId: state.conversationId, fieldId: fieldId, cancelToken: _cancel)
        .listen(
          _handle,
          onError: (Object e) =>
              _fail(e is AppException ? e : const UnknownException('The assistant could not answer.')),
          onDone: () {
            if (!_ended) _fail(const NetworkException('The reply stopped before it finished. Please try again.'));
          },
          cancelOnError: true,
        );
  }

  void _handle(ChatStreamEvent event) {
    final run = state.run;
    if (run == null) return;
    switch (event) {
      case StreamStarted(:final conversationId, :final fieldId):
        state = state.copyWith(
            conversationId: conversationId, fieldId: fieldId, title: state.title ?? _titleOf(run.question));
        ref.invalidate(conversationsProvider);
      case StreamTool(:final name):
        state = state.copyWith(run: run.copyWith(tool: name));
      case StreamDelta(:final text):
        state = state.copyWith(run: run.copyWith(text: run.text + text, clearTool: true));
      case StreamReset():
        state = state.copyWith(run: run.copyWith(text: ''));
      case StreamDone(:final reply):
        _ended = true;
        final action = reply.action;
        state = state.copyWith(
          conversationId: reply.conversationId,
          messages: [
            ...state.messages,
            ChatMessage(speaker: Speaker.me, text: run.question),
            ChatMessage(speaker: Speaker.assistant, text: reply.text, traceId: reply.traceId, actionId: action?.id),
          ],
          replies: {...state.replies, reply.traceId: reply},
          actions: action == null ? null : {...state.actions, action.id: action},
          clearRun: true,
        );
        ref.invalidate(conversationsProvider);
      case StreamFailed(:final message, :final code, :final messageUr):
        _ended = true;
        _fail(BadRequestException(message, code: code, messageUr: messageUr));
    }
  }

  void _fail(AppException error) {
    _ended = true;
    final run = state.run;
    if (!ref.mounted || run == null || error is OperationCancelledException) {
      if (ref.mounted) state = state.copyWith(clearRun: true);
      return;
    }
    state = state.copyWith(run: run.copyWith(status: RunStatus.failed, error: error, clearTool: true));
  }

  /// Forget a failed question (its error bubble); [retry] asks it again.
  void dismissFailure({bool retry = false}) {
    final run = state.run;
    if (run == null || run.status != RunStatus.failed) return;
    state = state.copyWith(clearRun: true);
    if (retry) ask(run.question);
  }

  Future<void> giveFeedback(int traceId, int value) async {
    final previous = state.feedback;
    state = state.copyWith(feedback: {...previous, traceId: value});
    final result = await _repo.feedback(traceId, value);
    if (ref.mounted && !result.isSuccess) state = state.copyWith(feedback: previous);
  }

  /// Confirm or cancel a pump proposal. The backend runs the same checks as a manual start.
  Future<AppException?> resolve(String actionId, {required bool confirm}) async {
    if (state.resolving.contains(actionId)) return null;
    state = state.copyWith(resolving: {...state.resolving, actionId});
    final result = confirm ? await _repo.confirm(actionId) : await _repo.cancel(actionId);
    if (!ref.mounted) return null;
    final resolving = {...state.resolving}..remove(actionId);
    switch (result) {
      case Success(:final data):
        state = state.copyWith(actions: {...state.actions, actionId: data}, resolving: resolving);
        if (confirm) {
          ref.invalidate(pumpStatusProvider(data.fieldId));
          ref.invalidate(fieldEventsProvider(data.fieldId));
          ref.invalidate(fieldsProvider);
        }
        return null;
      case Failure(:final error):
        state = state.copyWith(resolving: resolving);
        unawaited(_fetchAction(actionId));
        return error;
    }
  }

  static String _titleOf(String q) => q.length <= 60 ? q : '${q.substring(0, 57)}…';
}

final assistantChatProvider = NotifierProvider<AssistantChatController, ChatState>(AssistantChatController.new);

/// The farmer's recent conversations.
final conversationsProvider = FutureProvider.autoDispose<List<ConversationSummary>>((ref) async {
  ref.watch(currentUserProvider.select((u) => u?.username));
  return (await ref.watch(assistantRepositoryProvider).conversations()).getOrThrow();
});
