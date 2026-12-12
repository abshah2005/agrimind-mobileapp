import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';
import '../../fields/fields.dart';
import '../application/price_wording.dart';
import '../application/prices_providers.dart';
import '../models/price_backtest.dart';
import '../models/price_forecast.dart';
import '../models/price_history.dart';
import 'widgets/price_chart.dart';
import 'widgets/reliability_card.dart';
import 'widgets/sell_card.dart';

/// Prices tab (design: M-Prices): when to sell, the forecast, price history and how far the
/// forecast can be trusted, for one crop at a time (Lahore mandi).
class PricesScreen extends ConsumerWidget {
  const PricesScreen({super.key});

  static const spans = [(65, '3M'), (250, '1Y'), (750, '3Y')];

  Future<void> _refresh(WidgetRef ref, String crop) async {
    ref.invalidate(priceForecastProvider(crop));
    ref.invalidate(priceBacktestProvider(crop));
    ref.invalidate(priceLastSyncProvider);
    for (final s in spans) {
      ref.invalidate(priceHistoryProvider((crop: crop, days: s.$1)));
    }
    await ref.read(priceForecastProvider(crop).future).then((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crop = ref.watch(selectedCropProvider);
    final forecast = ref.watch(priceForecastProvider(crop));
    final lastSync = ref.watch(priceLastSyncProvider).value;
    final today = ref.watch(todayProvider);

    return AppScreen(
      title: 'Crop prices',
      subtitle: lastSync == null ? null : 'Updated ${_updated(lastSync, today)}',
      below: PickerPill(
        label: cropDisplayName(crop),
        detail: 'Lahore mandi',
        semanticLabel: '${cropDisplayName(crop)}, Lahore mandi. Change crop',
        onTap: () => _pickCrop(context, ref, crop),
      ),
      onRefresh: () => _refresh(ref, crop),
      body: AsyncStateSwitcher(
        stateKey: switch (forecast) {
          AsyncValue(hasValue: true) => 'data-$crop',
          AsyncError() => 'error-$crop',
          _ => 'loading-$crop',
        },
        child: switch (forecast) {
          AsyncValue(:final PriceForecast value) => _Body(crop: crop, forecast: value),
          AsyncError(:final error) =>
            ErrorState(error: error, onRetry: () => ref.invalidate(priceForecastProvider(crop))),
          _ => const SkeletonList(count: 4),
        },
      ),
    );
  }

  static String _updated(DateTime t, DayKey today) =>
      DayKey.ofInstant(t) == today ? 'today, ${PkTime.hm(t)}' : PkTime.dayTime(t);

  Future<void> _pickCrop(BuildContext context, WidgetRef ref, String current) async {
    final crops = await ref.read(cropsProvider.future).catchError((Object _) => <String>[current]);
    if (!context.mounted) return;
    final fieldCrops = {for (final f in ref.read(fieldsProvider).value ?? const <Field>[]) f.crop};
    final chosen = await showAppSheet<String>(
      context: context,
      title: 'Choose a crop',
      trailingLabel: 'Lahore mandi',
      builder: (context) => Column(
        children: [
          for (final c in crops)
            SheetOption(
              title: cropDisplayName(c),
              subtitle: fieldCrops.contains(c) ? 'On your fields' : null,
              selected: c == current,
              onTap: () => Navigator.of(context).pop(c),
            ),
        ],
      ),
    );
    if (chosen != null) ref.read(pickedCropProvider.notifier).select(chosen);
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.crop, required this.forecast});

  final String crop;
  final PriceForecast forecast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backtest = ref.watch(priceBacktestProvider(crop));
    final (change, changeTone) = changeWording(forecast.change);
    final picp = forecast.model.backtestPicp80;

    return CardStack(
      children: [
        SellCard(forecast: forecast),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PriceTile(
                label: 'Forecast, ${forecast.forecastDate.shortLabel}',
                value: Fmt.grouped(forecast.forecastPrice),
                footnote: change,
                footnoteTone: changeTone,
              ),
            ),
            SizedBox(width: context.space.s3),
            Expanded(
              child: _PriceTile(
                label: 'Likely range',
                value: '${Fmt.grouped(forecast.rangeLow)}–${Fmt.grouped(forecast.rangeHigh)}',
                showRs: false,
                footnote: picp == null ? '8 in 10 should land here' : '${(picp * 10).round()} in 10 forecasts',
              ),
            ),
          ],
        ),
        if (forecast.model.problem != null)
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                    padding: EdgeInsets.only(top: context.space.s1 + 2), child: const StatusDot(tone: Tone.warning)),
                SizedBox(width: context.space.s3),
                Expanded(
                  child: Text(
                    'The trained model is not in use: ${forecast.model.problem}. The forecast assumes the price stays the same.',
                    style: context.type.bodySm,
                  ),
                ),
              ],
            ),
          ),
        _HistoryCard(crop: crop, forecast: forecast),
        switch (backtest) {
          AsyncValue(:final PriceBacktest value) => ReliabilityCard(backtest: value),
          AsyncValue(hasValue: true) || AsyncError() => const SizedBox.shrink(),
          _ => SkeletonBox(height: 220, radius: context.shape.radiusLg),
        },
      ],
    );
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile(
      {required this.label, required this.value, required this.footnote, this.footnoteTone, this.showRs = true});

  final String label;
  final String value;
  final String footnote;
  final Tone? footnoteTone;
  final bool showRs;

  @override
  Widget build(BuildContext context) {
    final tone = footnoteTone;
    return Semantics(
      container: true,
      label: '$label: ${showRs ? 'Rs ' : ''}$value. $footnote',
      excludeSemantics: true,
      child: AppCard(
        padding: EdgeInsets.all(context.space.s3 + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.type.label.copyWith(color: context.colors.textTertiary)),
            SizedBox(height: context.space.s2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(TextSpan(children: [
                if (showRs)
                  TextSpan(text: 'Rs ', style: context.type.statUnit.copyWith(color: context.colors.textTertiary)),
                TextSpan(text: value, style: context.type.statMd),
              ])),
            ),
            SizedBox(height: context.space.s1),
            Text(
              footnote,
              style: context.type.bodySm.copyWith(
                color: tone == null || tone == Tone.neutral ? null : tone.colorsOf(context).fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends ConsumerStatefulWidget {
  const _HistoryCard({required this.crop, required this.forecast});

  final String crop;
  final PriceForecast forecast;

  @override
  ConsumerState<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends ConsumerState<_HistoryCard> {
  int _days = 65;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(priceHistoryProvider((crop: widget.crop, days: _days)));
    final f = widget.forecast;
    final method = f.model.isNaive ? 'forecast assumes no change' : 'forecast by ${f.model.label}';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: 'Price and forecast',
            subtitle: '${f.unit} · $method',
            trailing: AppSegmented<int>(
              semanticLabel: 'Time span',
              segments: PricesScreen.spans,
              selected: _days,
              onChanged: (d) => setState(() => _days = d),
            ),
          ),
          SizedBox(height: context.space.s4),
          switch (history) {
            AsyncValue(:final PriceHistory value) => PriceChart(history: value, forecast: f),
            AsyncError() => SizedBox(
                height: 220,
                child: Center(
                    child: Text('Price history could not load. Pull down to retry.', style: context.type.bodySm)),
              ),
            _ => SkeletonBox(height: 220, radius: context.shape.radiusMd),
          },
          if (f.source.isNotEmpty) ...[
            SizedBox(height: context.space.s3),
            Text('Source: ${f.source}', style: context.type.caption.copyWith(color: context.colors.textTertiary)),
          ],
        ],
      ),
    );
  }
}
