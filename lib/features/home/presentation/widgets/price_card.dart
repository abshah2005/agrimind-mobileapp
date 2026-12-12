import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../../prices/prices.dart';

/// "Cabbage price" style card (design: M-Home).
class PriceCard extends StatelessWidget {
  const PriceCard({super.key, required this.cropName, required this.forecast, required this.onAllCrops});

  final String cropName;
  final PriceForecast forecast;
  final VoidCallback onAllCrops;

  @override
  Widget build(BuildContext context) {
    final window = forecast.sellingWindow;
    final (label, tone) = switch (window.advice) {
      SellAdvice.sellNow => ('Sell now', Tone.success),
      SellAdvice.wait when window.daysAhead > 0 => (
          'Better in ${window.daysAhead} ${window.daysAhead == 1 ? 'day' : 'days'}',
          Tone.info
        ),
      SellAdvice.wait => ('Hold for now', Tone.info),
      SellAdvice.withheld => ('No advice yet', Tone.neutral),
    };
    final old = forecast.dataAgeDays > 3;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(title: '$cropName price', trailing: TextAction(label: 'All crops', onTap: onAllCrops)),
          SizedBox(height: context.space.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: 'Rs ', style: context.type.statUnit.copyWith(color: context.colors.textTertiary)),
                TextSpan(text: Fmt.grouped(forecast.lastKnownPrice), style: context.type.statMd),
              ])),
              const Spacer(),
              Padding(
                padding: EdgeInsets.only(bottom: context.space.s1),
                child: StatusText(label: label, tone: tone, dot: true),
              ),
            ],
          ),
          SizedBox(height: context.space.s1),
          Text(
            'per 100 kg · ${old ? 'last price ${forecast.lastKnownDate.shortLabel}' : forecast.source}',
            style: context.type.bodySm.copyWith(color: old ? context.colors.warning.fg : context.colors.textTertiary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
