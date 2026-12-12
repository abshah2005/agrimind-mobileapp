import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';

/// The message box: grows to five lines, counts characters near the limit, sends with the
/// button (Enter adds a line, as farmers expect on a phone keyboard).
class Composer extends StatelessWidget {
  const Composer({super.key, required this.controller, required this.busy, required this.onSend, this.maxLength = 500});

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSend;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final length = value.text.characters.length;
        final canSend = !busy && value.text.trim().isNotEmpty;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                style: context.type.body.copyWith(fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Poochein… (Roman Urdu, اردو or English)',
                  counterText: length > maxLength - 80 ? '$length/$maxLength' : null,
                ),
              ),
            ),
            SizedBox(width: context.space.s2),
            Padding(
              padding: EdgeInsets.only(bottom: length > maxLength - 80 ? context.space.s5 : 0),
              child: IconButton.filled(
                tooltip: 'Send',
                onPressed: canSend ? onSend : null,
                style: IconButton.styleFrom(
                  backgroundColor: context.colors.brandSolid,
                  foregroundColor: context.colors.textInverse,
                  disabledBackgroundColor: context.colors.muted,
                  minimumSize: Size.square(context.shape.controlHeight),
                  shape: RoundedRectangleBorder(borderRadius: context.shape.controlRadius),
                ),
                icon: busy
                    ? SizedBox.square(
                        dimension: context.shape.iconSm,
                        child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textTertiary),
                      )
                    : const Icon(AppIcons.send),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The empty chat: a greeting and starter questions.
class ChatWelcome extends StatelessWidget {
  const ChatWelcome({super.key, required this.chips, required this.onPick, required this.enabled});

  final List<String> chips;
  final ValueChanged<String> onPick;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.space.s8),
      child: Column(
        children: [
          const BrandMark(),
          SizedBox(height: context.space.s3),
          Text('Assalam o alaikum!', style: context.type.sectionTitle),
          SizedBox(height: context.space.s1),
          Text(
            'Paani, pump, rate, mausam, khad, quota ya kasht ke baare mein poochein. Roman Urdu, اردو ya English.',
            textAlign: TextAlign.center,
            style: context.type.body.copyWith(color: context.colors.textSecondary),
          ),
          SizedBox(height: context.space.s6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: context.space.s2,
            runSpacing: context.space.s2,
            children: [
              for (final c in chips)
                AppButton(
                    label: c,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: enabled ? () => onPick(c) : null),
            ],
          ),
        ],
      ),
    );
  }
}
