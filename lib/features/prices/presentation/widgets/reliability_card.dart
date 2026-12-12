import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../application/price_wording.dart';
import '../../models/price_backtest.dart';

/// "How reliable is this?" (design: M-Prices): every method's backtest against "price stays the same".
class ReliabilityCard extends StatelessWidget {
  const ReliabilityCard({super.key, required this.backtest});

  final PriceBacktest backtest;

  @override
  Widget build(BuildContext context) {
    final folds = backtest.models.firstOrNull?.folds ?? 0;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding:
                EdgeInsets.fromLTRB(context.space.s4, context.space.s3 + 2, context.space.s4, context.space.s1 + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardHeader(
                    title: 'How reliable is this?', trailing: AppBadge(label: 'Backtest', tone: Tone.info)),
                SizedBox(height: context.space.s1),
                Text(
                  '${folds > 0 ? 'Tested on $folds periods the models never saw. ' : ''}${reliabilityVerdict(backtest)}',
                  style: context.type.bodySm,
                ),
              ],
            ),
          ),
          for (final m in backtest.models) _ScoreRow(score: m, inUse: m.type == backtest.served),
          SizedBox(height: context.space.s2),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.score, required this.inUse});

  final PriceModelScore score;
  final bool inUse;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (trailing, tone) = score.isBaseline
        ? (score.maeDay7 == null ? '–' : Fmt.rupees(score.maeDay7!), Tone.neutral)
        : vsBaselineWording(score.mase);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(
                  text: score.displayName,
                  style: context.type.bodyStrong,
                  children: [
                    if (inUse) TextSpan(text: ' · in use', style: context.type.body.copyWith(color: c.textTertiary))
                  ],
                )),
                Text(scoreDetail(score), style: context.type.bodySm.copyWith(color: c.textTertiary)),
              ],
            ),
          ),
          SizedBox(width: context.space.s3),
          Text(
            trailing,
            style: context.type.bodyStrong
                .copyWith(color: tone == Tone.neutral ? c.textPrimary : tone.colorsOf(context).fg),
          ),
        ],
      ),
    );
  }
}
