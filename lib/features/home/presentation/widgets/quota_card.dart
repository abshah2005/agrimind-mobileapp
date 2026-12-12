import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../../quota/quota.dart';

/// "Season quota" card (design: M-Home): water and fertilizer left, with use bars.
class QuotaCard extends StatelessWidget {
  const QuotaCard({super.key, required this.quota, this.onOpen});

  final SeasonQuota quota;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    if (!quota.isSet) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CardHeader(title: 'Season quota'),
            SizedBox(height: context.space.s2),
            Text('No quota has been set for you this season yet.', style: context.type.bodySm),
          ],
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(
            title: 'Season quota',
            subtitle: quota.seasonLabel.isEmpty ? null : quota.seasonLabel,
            trailing: onOpen == null ? null : TextAction(label: 'My quota', onTap: onOpen!),
          ),
          SizedBox(height: context.space.s3),
          _UsageRow(
            label: 'Water',
            left: '${Fmt.litres(quota.water.remaining)} left',
            fraction: quota.water.usedFraction,
            color: _barColor(context, quota.water.usedPercent, context.colors.chart1),
          ),
          SizedBox(height: context.space.s3),
          _UsageRow(
            label: 'Fertilizer',
            left: '${Fmt.grouped(quota.fertilizer.remaining)} kg left',
            fraction: quota.fertilizer.usedFraction,
            color: _barColor(context, quota.fertilizer.usedPercent, context.colors.chart3),
          ),
        ],
      ),
    );
  }

  Color _barColor(BuildContext context, double usedPercent, Color normal) {
    if (usedPercent >= 100) return context.colors.danger.solid;
    if (usedPercent >= 80) return context.colors.warning.solid;
    return normal;
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.label, required this.left, required this.fraction, required this.color});

  final String label;
  final String left;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: context.type.bodySm)),
            Text(left, style: context.type.bodyStrong),
          ],
        ),
        SizedBox(height: context.space.s1 + 2),
        ThinProgressBar(value: fraction, color: color, semanticLabel: '$label used'),
      ],
    );
  }
}
