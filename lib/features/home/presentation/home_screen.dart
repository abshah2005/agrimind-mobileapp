import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';
import '../../fields/fields.dart';
import '../../irrigation/irrigation.dart';
import '../../prices/prices.dart';
import '../../pump/pump.dart';
import '../../quota/quota.dart';
import '../application/today_tasks.dart';
import 'widgets/price_card.dart';
import 'widgets/quota_card.dart';
import 'widgets/today_card.dart';

/// Home tab: "Your farm today" (design: M-Home). Every card loads on its own, so one slow or
/// failing source (say the quota ledger) never blanks the rest of the screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref, Field? field) async {
    ref.invalidate(fieldsProvider);
    ref.invalidate(myQuotaProvider);
    if (field != null) {
      ref.invalidate(sensorReadingProvider(field.id));
      ref.invalidate(irrigationAdviceProvider(field.id));
      ref.invalidate(fieldWeatherProvider(field.id));
      ref.invalidate(sensorHistoryProvider((fieldId: field.id, hours: 24)));
      ref.invalidate(priceForecastProvider(field.crop));
    }
    await ref.read(fieldsProvider.future).catchError((Object _) => const <Field>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final selected = ref.watch(selectedFieldProvider);
    final field = selected.value;

    return AppScreen(
      title: 'Your farm today',
      subtitle: today.longLabel,
      below: const FieldSwitcher(),
      onRefresh: () => _refresh(ref, field),
      body: AsyncStateSwitcher(
        stateKey: switch (selected) {
          AsyncValue(hasValue: true, value: null) => 'empty',
          AsyncValue(hasValue: true) => 'data-${field?.id}',
          AsyncError() => 'error',
          _ => 'loading',
        },
        child: switch (selected) {
          AsyncValue(hasValue: true, value: final Field f) => _FieldDashboard(field: f),
          AsyncValue(hasValue: true) => const EmptyState(
              icon: AppIcons.field,
              title: 'No fields yet',
              message: 'Your agriculture office adds your fields to AgriMind. Ask them to set yours up.',
            ),
          AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(fieldsProvider)),
          _ => const SkeletonList(count: 4),
        },
      ),
    );
  }
}

class _FieldDashboard extends ConsumerWidget {
  const _FieldDashboard({required this.field});

  final Field field;

  Future<void> _onAction(BuildContext context, WidgetRef ref, TodayAction action, IrrigationAdvice? advice) async {
    switch (action) {
      case TodayAction.startIrrigation:
        final plan = advice == null ? null : (waterMm: advice.waterMm, litres: advice.waterLitres);
        final started = await confirmAndStartPump(context, ref, field, plan: plan);
        if (started && context.mounted) context.go(PumpRoutes.root);
      case TodayAction.seePrices:
        ref.read(pickedCropProvider.notifier).followField();
        context.go(PricesRoutes.root);
      case TodayAction.sensorHelp:
        _showSensorHelp(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advice = ref.watch(irrigationAdviceProvider(field.id));
    final forecast = ref.watch(priceForecastProvider(field.crop));
    final reading = ref.watch(sensorReadingProvider(field.id));
    final weather = ref.watch(fieldWeatherProvider(field.id));
    final quota = ref.watch(myQuotaProvider);

    final skipped = ref.watch(skipTodayProvider(field.id));
    final tasks = buildTodayTasks(
      field: field,
      advice: advice.value,
      forecast: forecast.value,
      irrigationSkipped: skipped,
    );
    final updated = reading.value?.timestamp ?? advice.value?.readingTime;

    return CardStack(
      children: [
        TodayCard(
          tasks: tasks,
          updatedLabel: updated == null ? null : 'Updated ${PkTime.hm(updated)}',
          loading: advice.isLoading || forecast.isLoading,
          onAction: (a) => _onAction(context, ref, a, advice.value),
        ),
        _StatsGrid(reading: reading, weather: weather),
        _MoistureCard(field: field),
        switch (forecast) {
          AsyncValue(:final PriceForecast value) => PriceCard(
              cropName: field.cropName,
              forecast: value,
              onAllCrops: () {
                ref.read(pickedCropProvider.notifier).followField();
                context.go(PricesRoutes.root);
              },
            ),
          AsyncError() =>
            _InlineNotice(title: '${field.cropName} price', message: 'Prices are not available right now.'),
          _ => SkeletonBox(height: 112, radius: context.shape.radiusLg),
        },
        switch (quota) {
          AsyncValue(hasValue: true, value: null) => const SizedBox.shrink(),
          AsyncValue(:final SeasonQuota value) => QuotaCard(quota: value),
          AsyncError() => const _InlineNotice(
              title: 'Season quota',
              message: 'The quota ledger cannot be reached right now. Your quota is safe; try again later.',
            ),
          _ => SkeletonBox(height: 132, radius: context.shape.radiusLg),
        },
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.reading, required this.weather});

  final AsyncValue<SensorReading> reading;
  final AsyncValue<WeatherForecast> weather;

  @override
  Widget build(BuildContext context) {
    final r = reading.value;
    final w = weather.value;
    final source = r == null ? null : (r.simulated ? 'Simulated' : 'Live from sensor');
    final low = r != null && r.soilMoisture < AppConfig.irrigationTriggerPct;
    String value(double? v, {int places = 0}) =>
        v == null ? (reading.hasError ? '–' : '…') : Fmt.decimal(v, places: places);

    final tiles = [
      StatTile(
        label: 'Soil moisture',
        value: value(r?.soilMoisture),
        unit: '%',
        status: r == null ? null : (low ? 'Low' : 'OK'),
        statusTone: low ? Tone.warning : Tone.success,
        footnote: 'Trigger ${Fmt.decimal(AppConfig.irrigationTriggerPct)}%',
      ),
      StatTile(
        label: 'Rain, 48 h',
        value: w == null ? (weather.hasError ? '–' : '…') : Fmt.decimal(w.rainNext48hMm),
        unit: 'mm',
        footnote: w == null ? null : rainFootnote(w.rainTodayMm, w.rainTomorrowMm),
      ),
      StatTile(label: 'Temperature', value: value(r?.temperature), unit: '°C', footnote: source),
      StatTile(label: 'Humidity', value: value(r?.humidity), unit: '%', footnote: source),
    ];

    final gap = context.space.s3;
    return Column(
      children: [
        Row(children: [Expanded(child: tiles[0]), SizedBox(width: gap), Expanded(child: tiles[1])]),
        SizedBox(height: gap),
        Row(children: [Expanded(child: tiles[2]), SizedBox(width: gap), Expanded(child: tiles[3])]),
      ],
    );
  }
}

class _MoistureCard extends ConsumerWidget {
  const _MoistureCard({required this.field});

  final Field field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(sensorHistoryProvider((fieldId: field.id, hours: 24)));
    final simulated = history.value?.simulated ?? field.readingsSimulated;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: 'Soil moisture',
            subtitle: 'Last 24 h${simulated ? ' · simulated' : ''}',
            trailing: TextAction(label: 'Details', onTap: () => context.go(IrrigationRoutes.root)),
          ),
          SizedBox(height: context.space.s3),
          switch (history) {
            AsyncValue(:final SensorHistory value) =>
              MoistureChart(points: value.points, trigger: AppConfig.irrigationTriggerPct),
            AsyncError() => SizedBox(
                height: 140,
                child: Center(child: Text('The chart could not load.', style: context.type.bodySm)),
              ),
            _ => SkeletonBox(height: 140, radius: context.shape.radiusMd),
          },
        ],
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardHeader(title: title),
            SizedBox(height: context.space.s2),
            Text(message, style: context.type.bodySm),
          ],
        ),
      );
}

void _showSensorHelp(BuildContext context) {
  final steps = [
    'Check the sensor box has power: its light should be on.',
    'Make sure the Wi-Fi it uses is working near the field.',
    'Switch the box off, wait 10 seconds, and switch it on again.',
    'Still offline after 5 minutes? Call your agriculture office.',
  ];
  showAppSheet<void>(
    context: context,
    title: 'Reconnect the sensor',
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Until it reconnects, AgriMind simulates readings so advice keeps working.',
            style: context.type.body.copyWith(color: context.colors.textSecondary),
          ),
          SizedBox(height: context.space.s4),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: context.space.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.colors.subtle, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: context.type.label),
                  ),
                  SizedBox(width: context.space.s3),
                  Expanded(child: Text(steps[i], style: context.type.body)),
                ],
              ),
            ),
          SizedBox(height: context.space.s2),
          AppButton(
              label: 'Done',
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    ),
  );
}
