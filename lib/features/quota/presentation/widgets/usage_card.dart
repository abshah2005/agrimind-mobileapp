import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../models/season_quota.dart';

/// "Water left" / "Fertilizer left" (design: M-Quota).
class UsageCard extends StatelessWidget {
  const UsageCard(
      {super.key, required this.title, required this.usage, required this.unit, required this.color, this.note});

  final String title;
  final QuotaUsage usage;

  /// "L" or "kg".
  final String unit;
  final Color color;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final used = usage.usedPercent;
    final (barColor, tone) = used >= 100
        ? (context.colors.danger.solid, Tone.danger)
        : used >= 80
            ? (context.colors.warning.solid, Tone.warning)
            : (color, Tone.neutral);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: context.type.label.copyWith(color: context.colors.textTertiary))),
              Text(
                '${Fmt.decimal(used, places: 0)}% used',
                style: context.type.label
                    .copyWith(color: tone == Tone.neutral ? context.colors.textSecondary : tone.colorsOf(context).fg),
              ),
            ],
          ),
          SizedBox(height: context.space.s2),
          Text.rich(TextSpan(children: [
            TextSpan(text: Fmt.grouped(usage.remaining), style: context.type.statLg),
            TextSpan(text: ' $unit', style: context.type.statUnit.copyWith(color: context.colors.textTertiary)),
          ])),
          SizedBox(height: context.space.s3),
          ThinProgressBar(value: usage.usedFraction, color: barColor, semanticLabel: '$title, used'),
          SizedBox(height: context.space.s2),
          Text('${Fmt.grouped(usage.used)} of ${Fmt.grouped(usage.quota)} $unit used', style: context.type.bodySm),
          if (note != null) ...[
            SizedBox(height: context.space.s1),
            Text(note!, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
          ],
        ],
      ),
    );
  }
}
