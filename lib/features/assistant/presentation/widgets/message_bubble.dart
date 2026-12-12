import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../application/assistant_wording.dart';
import '../../models/assistant_models.dart';

/// The farmer's messages are bubbles on the right; the assistant's replies are plain text under
/// a name tag, as on the web dashboard. Text is selectable (farmers copy figures).
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.speaker,
    required this.text,
    this.streaming = false,
    this.error = false,
    this.reply,
    this.feedback,
    this.onFeedback,
    this.onOpenSource,
    this.footer,
  });

  final Speaker speaker;
  final String text;
  final bool streaming;
  final bool error;

  /// Details of a finished reply (sources, tools, mode); null for saved messages from earlier sessions.
  final ChatReply? reply;
  final int? feedback;
  final ValueChanged<int>? onFeedback;
  final ValueChanged<String>? onOpenSource;

  /// The proposal card, under the reply.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.type.body.copyWith(color: error ? c.danger.fg : c.textPrimary, height: 1.45);
    final body = SelectableText.rich(
      TextSpan(
        text: text,
        children: [
          if (streaming) TextSpan(text: ' ▍', style: style.copyWith(color: c.textTertiary)),
        ],
      ),
      style: style,
    );

    if (speaker == Speaker.me) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2 + 2),
            decoration: BoxDecoration(color: c.subtle, borderRadius: context.shape.cardRadius),
            child: body,
          ),
        ),
      );
    }

    final r = reply;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AssistantTag(),
        SizedBox(height: context.space.s1),
        body,
        if (r != null && r.sources.isNotEmpty) _Sources(sources: r.sources, onOpen: onOpenSource),
        if (footer != null) footer!,
        if (r != null && !streaming) ...[
          SizedBox(height: context.space.s2),
          Row(
            children: [
              Expanded(
                child: Text(replyFootnote(r), style: context.type.caption.copyWith(color: c.textTertiary)),
              ),
              if (onFeedback != null) ...[
                _Thumb(
                    icon: Icons.thumb_up_alt_outlined,
                    label: 'Helpful',
                    on: feedback == 1,
                    onTap: () => onFeedback!(1)),
                _Thumb(
                    icon: Icons.thumb_down_alt_outlined,
                    label: 'Not helpful',
                    on: feedback == -1,
                    onTap: () => onFeedback!(-1)),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// "AgriMind" name tag above a reply.
class AssistantTag extends StatelessWidget {
  const AssistantTag({super.key});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const BrandMark(size: 18),
          SizedBox(width: context.space.s1 + 2),
          Text('AgriMind', style: context.type.label.copyWith(color: context.colors.textTertiary)),
        ],
      );
}

/// "Soch raha hoon…" / "Checking weather forecast…" before the first words arrive.
class ThinkingRow extends StatelessWidget {
  const ThinkingRow({super.key, this.tool});

  final String? tool;

  @override
  Widget build(BuildContext context) {
    final label = tool == null ? 'Soch raha hoon…' : toolActivity(tool!);
    return Semantics(
      liveRegion: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AssistantTag(),
          SizedBox(height: context.space.s2),
          Row(
            children: [
              SizedBox.square(
                dimension: context.shape.iconSm,
                child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textTertiary),
              ),
              SizedBox(width: context.space.s2),
              Text(label, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sources extends StatelessWidget {
  const _Sources({required this.sources, required this.onOpen});

  final List<ChatSource> sources;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: context.space.s2),
      padding: EdgeInsets.only(top: context.space.s2),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.borderSubtle))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sources', style: context.type.label.copyWith(color: context.colors.textTertiary)),
          for (final s in sources)
            InkWell(
              onTap: s.url == null || onOpen == null ? null : () => onOpen!(s.url!),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: context.space.s1),
                child: Text.rich(
                  TextSpan(
                    text: '[${s.n}] ',
                    style: context.type.bodySm,
                    children: [
                      TextSpan(
                        text: s.title,
                        style: context.type.bodySm.copyWith(color: s.url == null ? null : context.colors.brandText),
                      ),
                      TextSpan(
                        text: ' · ${s.publisher}${s.page == null ? '' : ', page ${s.page}'}',
                        style: context.type.bodySm.copyWith(color: context.colors.textTertiary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.icon, required this.label, required this.on, required this.onTap});

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: on,
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          icon: Icon(icon, size: context.shape.iconSm),
          color: on ? context.colors.brandText : context.colors.textTertiary,
        ),
      );
}
