import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../models/irrigation_advice.dart';

/// The decision for today (design: M-Irrigation first card): what to do, how much, why, and
/// the two actions. Skipping is remembered on this phone until midnight.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.advice,
    required this.areaAcre,
    required this.timeLabel,
    required this.skipped,
    required this.onStart,
    required this.onSkipChanged,
  });

  final IrrigationAdvice advice;
  final double areaAcre;
  final String? timeLabel;
  final bool skipped;
  final VoidCallback onStart;
  final ValueChanged<bool> onSkipChanged;

  @override
  Widget build(BuildContext context) {
    final irrigate = advice.irrigate;
    final tone = !irrigate ? Tone.success : (skipped ? Tone.neutral : Tone.warning);
    final kicker = !irrigate ? 'No action today' : (skipped ? 'Skipped for today' : 'Action today');
    final acres = '${Fmt.decimal(areaAcre)} ${areaAcre == 1 ? 'acre' : 'acres'}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StatusText(label: kicker, tone: tone, dot: true),
              if (timeLabel != null)
                Text(' · $timeLabel', style: context.type.caption.copyWith(color: context.colors.textTertiary)),
            ],
          ),
          SizedBox(height: context.space.s2),
          Semantics(
            header: true,
            child: Text(
              irrigate ? 'Irrigate ${Fmt.decimal(advice.waterMm)} mm' : 'No irrigation needed',
              style: context.type.display,
            ),
          ),
          if (irrigate) ...[
            SizedBox(height: context.space.s1),
            Text(
              '${Fmt.grouped(advice.waterLitres)} L for $acres',
              style: context.type.bodySm.copyWith(color: context.colors.textTertiary),
            ),
          ],
          if (advice.reason.isNotEmpty) ...[
            SizedBox(height: context.space.s3),
            Text(advice.reason, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          ],
          if (irrigate) ...[
            SizedBox(height: context.space.s4),
            if (skipped)
              AppButton(
                label: 'Undo skip',
                icon: AppIcons.refresh,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => onSkipChanged(false),
              )
            else
              Row(
                children: [
                  AppButton(
                      label: 'Skip today', variant: AppButtonVariant.secondary, onPressed: () => onSkipChanged(true)),
                  SizedBox(width: context.space.s2),
                  Expanded(
                    child: AppButton(label: 'Start irrigation', icon: AppIcons.play, expand: true, onPressed: onStart),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
