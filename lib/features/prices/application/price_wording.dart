import 'package:flutter/foundation.dart';

import '../../../core/format/fmt.dart';
import '../../../core/ui/tone.dart';
import '../models/price_backtest.dart';
import '../models/price_forecast.dart';

/// The "When to sell" card's words. Same rules as the web dashboard.
@immutable
class SellWording {
  const SellWording({required this.tone, required this.title, required this.paragraph});

  final Tone tone;
  final String title;
  final String paragraph;
}

SellWording sellWording(PriceForecast f) {
  final w = f.sellingWindow;
  final title = switch (w.advice) {
    SellAdvice.sellNow => 'Sell now',
    SellAdvice.wait => w.sellOn == null ? 'Wait to sell' : 'Wait, sell around ${w.sellOn!.shortLabel}',
    SellAdvice.withheld => 'Advice withheld',
  };
  final loss = w.storageLossPerDayPct <= 0
      ? null
      : w.storageLossAssumed
          ? 'Storage loss is assumed at ${Fmt.decimal(w.storageLossPerDayPct)}% a day and not yet checked in the field.'
          : 'Counts a storage loss of ${Fmt.decimal(w.storageLossPerDayPct)}% a day.';
  final withheld = w.withheldReason == null ? null : '${w.withheldReason} On that data the advice would be:';
  return SellWording(
    tone: w.advice == SellAdvice.withheld ? Tone.warning : Tone.success,
    title: title,
    paragraph: [if (withheld != null) withheld, if (w.message.isNotEmpty) w.message, if (loss != null) loss].join(' '),
  );
}

/// Change from today's price to the forecast: ("No change", neutral) or ("Up Rs 450", good).
(String, Tone) changeWording(int change) {
  if (change == 0) return ('No change', Tone.neutral);
  return change > 0 ? ('Up ${Fmt.rupees(change)}', Tone.success) : ('Down ${Fmt.rupees(-change)}', Tone.danger);
}

/// Error against "price stays the same" (MASE 1.0) in words.
(String, Tone) vsBaselineWording(double? mase) {
  if (mase == null) return ('–', Tone.neutral);
  final diff = (mase - 1) * 100;
  if (diff.abs() < 0.05) return ('Same', Tone.neutral);
  if (diff < 0) return ('${diff.abs().toStringAsFixed(1)}% better', Tone.success);
  final text = diff >= 10 ? '${diff.round()}% worse' : '${diff.toStringAsFixed(1)}% worse';
  return (text, diff >= 25 ? Tone.danger : Tone.warning);
}

/// One sentence on which method the app uses and why.
String reliabilityVerdict(PriceBacktest b) {
  if (b.served == 'naive') return 'No model beat assuming the price stays the same, so the app uses that.';
  final served = b.models.where((m) => m.type == b.served).firstOrNull;
  return '${served?.displayName ?? b.served} did best on past data, so the app uses it.';
}

/// Detail line for a method's row.
String scoreDetail(PriceModelScore m) {
  String pct(double? v) => v == null ? '–' : '${(v * 100).round()}%';
  if (m.isBaseline) return 'Typical miss on day 7 · ${pct(m.picp80)} in range';
  final miss = m.maeDay7 == null ? '–' : Fmt.rupees(m.maeDay7!);
  return '$miss miss · ${pct(m.directionalAccuracy)} direction right';
}
