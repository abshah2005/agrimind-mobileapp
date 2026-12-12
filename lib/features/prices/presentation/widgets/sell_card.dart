import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../application/price_wording.dart';
import '../../models/price_forecast.dart';

/// "When to sell" (design: M-Prices first card).
class SellCard extends StatelessWidget {
  const SellCard({super.key, required this.forecast});

  final PriceForecast forecast;

  @override
  Widget build(BuildContext context) {
    final w = sellWording(forecast);
    final old = forecast.dataAgeDays > 14;
    final when = forecast.dataAgeDays == 0 ? 'today' : 'on ${forecast.lastKnownDate.shortLabel}';
    return AppCard(
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatusText(label: 'When to sell', tone: w.tone, dot: true),
            SizedBox(height: context.space.s2),
            Semantics(header: true, child: Text(w.title, style: context.type.statMd)),
            SizedBox(height: context.space.s2),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: context.space.s2,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: 'Rs ', style: context.type.statUnit.copyWith(color: context.colors.textTertiary)),
                  TextSpan(text: Fmt.grouped(forecast.lastKnownPrice), style: context.type.statLg),
                ])),
                Padding(
                  padding: EdgeInsets.only(bottom: context.space.s1),
                  child: Text('${forecast.perUnit} $when',
                      style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
                ),
              ],
            ),
            if (old) ...[
              SizedBox(height: context.space.s1),
              StatusText(label: 'The last price is ${forecast.dataAgeDays} days old', tone: Tone.warning),
            ],
            if (w.paragraph.isNotEmpty) ...[
              SizedBox(height: context.space.s3),
              Text(w.paragraph, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}
