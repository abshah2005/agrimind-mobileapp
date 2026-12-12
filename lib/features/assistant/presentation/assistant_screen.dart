import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';
import '../../auth/auth.dart';
import '../../fields/fields.dart';
import '../application/assistant_chat.dart';
import '../application/assistant_wording.dart';
import '../models/assistant_models.dart';
import 'widgets/composer.dart';
import 'widgets/message_bubble.dart';
import 'widgets/proposal_card.dart';

/// The AgriMind assistant: ask in Roman Urdu, Urdu or English. Replies stream in as they are
/// written; pump changes come as proposals the farmer confirms (backend ADR-0017).
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  /// Follow new text unless the farmer scrolled up to read.
  bool _follow = true;
  bool _atBottom = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd(animate: false));
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final bottom = _scroll.position.maxScrollExtent - _scroll.offset < 96;
    _follow = bottom;
    if (bottom != _atBottom) setState(() => _atBottom = bottom);
  }

  void _toEnd({bool animate = true}) {
    if (!_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    if (animate && !context.prefersReducedMotion) {
      _scroll.animateTo(end, duration: context.motion.standard, curve: context.motion.inPlace);
    } else {
      _scroll.jumpTo(end);
    }
  }

  void _send([String? chip]) {
    final question = chip ?? _text.text;
    if (question.trim().isEmpty) return;
    if (chip == null) _text.clear();
    _follow = true;
    ref.read(assistantChatProvider.notifier).ask(question);
  }

  Future<void> _openHistory() async {
    final chat = ref.read(assistantChatProvider.notifier);
    final picked = await showAppSheet<Object>(
      context: context,
      title: 'Conversations',
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final list = ref.watch(conversationsProvider);
          final current = ref.watch(assistantChatProvider).conversationId;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading: const Icon(AppIcons.newChat),
                title: const Text('New conversation'),
                onTap: () => Navigator.of(context).pop('new'),
              ),
              switch (list) {
                AsyncValue(:final List<ConversationSummary> value) when value.isEmpty => Padding(
                    padding: EdgeInsets.all(context.space.s5),
                    child: Text('No conversations yet.', style: context.type.bodySm),
                  ),
                AsyncValue(:final List<ConversationSummary> value) => Column(
                    children: [
                      for (final c in value)
                        SheetOption(
                          title: c.title,
                          subtitle: PkTime.dayTime(c.updatedAt),
                          selected: c.id == current,
                          onTap: () => Navigator.of(context).pop(c),
                        ),
                    ],
                  ),
                AsyncError(:final error) =>
                  ErrorState(error: error, onRetry: () => ref.invalidate(conversationsProvider)),
                _ => Padding(
                    padding: EdgeInsets.all(context.space.s5), child: const SkeletonList(count: 3, itemHeight: 48)),
              },
            ],
          );
        },
      ),
    );
    if (picked == 'new') chat.newConversation();
    if (picked is ConversationSummary) {
      _follow = true;
      await chat.open(picked);
      WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd(animate: false));
    }
  }

  Future<void> _resolve(String actionId, {required bool confirm}) async {
    final error = await ref.read(assistantChatProvider.notifier).resolve(actionId, confirm: confirm);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(assistantChatProvider);
    final user = ref.watch(currentUserProvider);
    final fields = ref.watch(fieldsProvider).value ?? const <Field>[];
    final selected = ref.watch(selectedFieldProvider).value;
    final topicId = chat.fieldId ?? (chat.conversationId == null ? selected?.id : null);
    final topic = fields.where((f) => f.id == topicId).firstOrNull;
    final government = !(user?.isFarmer ?? true);
    final now = ref.watch(clockProvider)();

    // Keep the latest words in view while a reply streams in.
    ref.listen(assistantChatProvider, (previous, next) {
      final grew = next.messages.length != previous?.messages.length ||
          next.run?.text.length != previous?.run?.text.length ||
          next.run?.status != previous?.run?.status;
      if (grew && _follow) WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd(animate: !next.replying));
    });

    final run = chat.run;
    final items = <Widget>[
      for (final m in chat.messages)
        MessageBubble(
          speaker: m.speaker,
          text: m.text,
          reply: m.traceId == null ? null : chat.replies[m.traceId],
          feedback: m.traceId == null ? null : chat.feedback[m.traceId],
          onFeedback:
              m.traceId == null ? null : (v) => ref.read(assistantChatProvider.notifier).giveFeedback(m.traceId!, v),
          onOpenSource: _openUrl,
          footer: m.actionId == null || chat.actions[m.actionId] == null
              ? null
              : ProposalCard(
                  action: chat.actions[m.actionId]!,
                  now: now,
                  busy: chat.resolving.contains(m.actionId),
                  onConfirm: () => _resolve(m.actionId!, confirm: true),
                  onCancel: () => _resolve(m.actionId!, confirm: false),
                ),
        ),
      if (run != null) ...[
        MessageBubble(speaker: Speaker.me, text: run.question),
        if (run.status == RunStatus.failed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MessageBubble(
                  speaker: Speaker.assistant, text: 'Jawab nahi mil saka: ${run.error?.message ?? ''}', error: true),
              SizedBox(height: context.space.s2),
              Wrap(
                spacing: context.space.s2,
                children: [
                  AppButton(
                    label: 'Try again',
                    icon: AppIcons.refresh,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => ref.read(assistantChatProvider.notifier).dismissFailure(retry: true),
                  ),
                  AppButton(
                    label: 'Dismiss',
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => ref.read(assistantChatProvider.notifier).dismissFailure(),
                  ),
                ],
              ),
            ],
          )
        else if (run.text.isEmpty)
          ThinkingRow(tool: run.tool)
        else
          MessageBubble(speaker: Speaker.assistant, text: run.text, streaming: true),
      ],
    ];

    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: chat.title ?? 'Assistant',
              subtitle: government
                  ? 'Department assistant, read-only'
                  : (topic == null ? 'Your assistant' : 'About ${topic.name}'),
              showBack: true,
              actions: [
                IconButton(
                  tooltip: 'New conversation',
                  icon: const Icon(AppIcons.newChat),
                  onPressed: chat.replying ? null : ref.read(assistantChatProvider.notifier).newConversation,
                ),
                IconButton(tooltip: 'Conversations', icon: const Icon(AppIcons.history), onPressed: _openHistory),
              ],
            ),
            Divider(height: 1, color: context.colors.borderDefault),
            Expanded(
              child: Stack(
                children: [
                  if (chat.loadError != null && chat.messages.isEmpty)
                    Center(
                      child:
                          ErrorState(error: chat.loadError!, onRetry: ref.read(assistantChatProvider.notifier).reload),
                    )
                  else if (chat.loading && chat.messages.isEmpty)
                    Padding(
                        padding: EdgeInsets.all(context.space.s4), child: const SkeletonList(count: 4, itemHeight: 64))
                  else
                    ListView(
                      controller: _scroll,
                      padding:
                          EdgeInsets.fromLTRB(context.space.s4, context.space.s4, context.space.s4, context.space.s6),
                      children: [
                        if (chat.isEmpty)
                          ChatWelcome(
                            chips: government ? governmentChips : farmerChips,
                            onPick: _send,
                            enabled: !chat.replying,
                          ),
                        for (final w in items) Padding(padding: EdgeInsets.only(bottom: context.space.s5), child: w),
                      ],
                    ),
                  if (!_atBottom && !chat.isEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: context.space.s3,
                      child: Center(
                        child: AppButton(
                          label: 'Jump to latest',
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.secondary,
                          onPressed: () {
                            _follow = true;
                            _toEnd();
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s2, context.space.s4, context.space.s2),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(top: BorderSide(color: context.colors.borderDefault)),
              ),
              child: Column(
                children: [
                  Composer(controller: _text, busy: chat.replying, onSend: _send),
                  SizedBox(height: context.space.s1),
                  Text(
                    government
                        ? 'It can read fields, pumps, quotas, prices and weather, and change nothing.'
                        : 'The pump only starts after you confirm.',
                    style: context.type.caption.copyWith(color: context.colors.textTertiary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
