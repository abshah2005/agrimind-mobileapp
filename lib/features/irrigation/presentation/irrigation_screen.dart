import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';
import '../../fields/fields.dart';
import '../../pump/pump.dart';
import '../application/irrigation_providers.dart';
import '../models/irrigation_advice.dart';
import '../models/policy_result.dart';
import '../models/weather_forecast.dart';
import 'widgets/action_card.dart';
import 'widgets/forecast_strip.dart';
import 'widgets/policy_card.dart';

/// Irrigation tab (design: M-Irrigation): today's decision, moisture and sensor state, history,
/// what-if, the week's weather and how the policies compare. Cards load independently.
class IrrigationScreen extends ConsumerWidget {
  const IrrigationScreen({super.key});

  Future<void> _refresh(WidgetRef ref, Field? field) async {
    ref.invalidate(fieldsProvider);
    if (field != null) {
      ref.invalidate(irrigationAdviceProvider(field.id));
      ref.invalidate(sensorReadingProvider(field.id));
      ref.invalidate(fieldWeatherProvider(field.id));
      ref.invalidate(fieldEventsProvider(field.id));
      for (final h in _MoistureHistoryCard.ranges) {
        ref.invalidate(sensorHistoryProvider((fieldId: field.id, hours: h.$1)));
      }
    }
    await ref.read(fieldsProvider.future).catchError((Object _) => const <Field>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedFieldProvider);
    final field = selected.value;
    return AppScreen(
      title: 'Irrigation',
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
          AsyncValue(hasValue: true, value: final Field f) => _IrrigationBody(field: f),
          AsyncValue(hasValue: true) => const EmptyState(
              icon: AppIcons.field,
              title: 'No fields yet',
              message: 'Irrigation advice appears here once your agriculture office adds a field for you.',
            ),
          AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(fieldsProvider)),
          _ => const SkeletonList(count: 4),
        },
      ),
    );
  }
}

class _IrrigationBody extends ConsumerWidget {
  const _IrrigationBody({required this.field});

  final Field field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advice = ref.watch(irrigationAdviceProvider(field.id));
    final reading = ref.watch(sensorReadingProvider(field.id));
    final weather = ref.watch(fieldWeatherProvider(field.id));
    final policies = ref.watch(policyResultsProvider);
    final skipped = ref.watch(skipTodayProvider(field.id));
    final today = ref.watch(todayProvider);

    return CardStack(
      children: [
        switch (advice) {
          AsyncValue(:final IrrigationAdvice value) => ActionCard(
              advice: value,
              areaAcre: field.areaAcre,
              timeLabel: value.readingTime == null ? null : PkTime.hm(value.readingTime!),
              skipped: skipped,
              onStart: () async {
                final started = await confirmAndStartPump(
                  context,
                  ref,
                  field,
                  plan: (waterMm: value.waterMm, litres: value.waterLitres),
                );
                if (started && context.mounted) context.go(PumpRoutes.root);
              },
              onSkipChanged: (v) => ref.read(skipTodayProvider(field.id).notifier).set(v),
            ),
          AsyncError(:final error) => AppCard(
              child: ErrorState(error: error, onRetry: () => ref.invalidate(irrigationAdviceProvider(field.id))),
            ),
          _ => SkeletonBox(height: 220, radius: context.shape.radiusLg),
        },
        _Tiles(field: field, reading: reading),
        _MoistureHistoryCard(field: field),
        _WhatIfCard(field: field, start: (reading.value?.soilMoisture ?? advice.value?.soilMoisture)),
        switch (weather) {
          AsyncValue(:final WeatherForecast value) => ForecastCard(forecast: value, today: today),
          AsyncError() => const _Notice(title: '7-day forecast', message: 'The forecast is not available right now.'),
          _ => SkeletonBox(height: 130, radius: context.shape.radiusLg),
        },
        switch (policies) {
          AsyncValue(:final List<PolicyResult> value) when value.isNotEmpty =>
            PolicyCard(results: value, methodInUse: advice.value?.method ?? ''),
          AsyncValue(hasValue: true) || AsyncError() => const SizedBox.shrink(),
          _ => SkeletonBox(height: 180, radius: context.shape.radiusLg),
        },
      ],
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.field, required this.reading});

  final Field field;
  final AsyncValue<SensorReading> reading;

  @override
  Widget build(BuildContext context) {
    final r = reading.value;
    final gap = r == null ? null : r.soilMoisture - AppConfig.irrigationTriggerPct;
    final gapText = gap == null
        ? null
        : gap.abs() < 0.5
            ? 'At the trigger'
            : '${Fmt.decimal(gap.abs())} ${gap.abs() == 1 ? 'pt' : 'pts'} ${gap > 0 ? 'above' : 'below'} trigger';

    final (sensorValue, sensorTone, sensorNote) = switch (field) {
      Field(hasDevice: false) => ('None', Tone.neutral, 'Simulated readings'),
      Field(deviceOnline: true) => (
          'Online',
          Tone.success,
          r?.simulated ?? false ? 'Partly simulated' : 'Live readings'
        ),
      _ => ('Offline', Tone.warning, 'Partly simulated'),
    };

    return Row(
      children: [
        Expanded(
          child: StatTile(
            label: 'Soil moisture',
            value: r == null ? (reading.hasError ? '–' : '…') : Fmt.decimal(r.soilMoisture, places: 0),
            unit: '%',
            footnote: gapText,
            status: gap == null ? null : (gap < 0 ? 'Low' : null),
            statusTone: Tone.warning,
          ),
        ),
        SizedBox(width: context.space.s3),
        Expanded(child: StatTile(label: 'Sensor', value: sensorValue, valueTone: sensorTone, footnote: sensorNote)),
      ],
    );
  }
}

class _MoistureHistoryCard extends ConsumerStatefulWidget {
  const _MoistureHistoryCard({required this.field});

  final Field field;

  static const ranges = [(1, '1H'), (24, '24H'), (168, '7D')];

  @override
  ConsumerState<_MoistureHistoryCard> createState() => _MoistureHistoryCardState();
}

class _MoistureHistoryCardState extends ConsumerState<_MoistureHistoryCard> {
  int _hours = 24;

  @override
  Widget build(BuildContext context) {
    final id = widget.field.id;
    final history = ref.watch(sensorHistoryProvider((fieldId: id, hours: _hours)));
    final starts = ref.watch(pumpStartsProvider(id));
    final last = history.value?.points.lastOrNull;
    final c = context.colors;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: 'Soil moisture',
            subtitle: last == null
                ? null
                : 'Last reading ${PkTime.hm(last.time)}${history.value!.simulated ? ' · simulated' : ''}',
            trailing: AppSegmented<int>(
              semanticLabel: 'Time range',
              segments: _MoistureHistoryCard.ranges,
              selected: _hours,
              onChanged: (h) => setState(() => _hours = h),
            ),
          ),
          SizedBox(height: context.space.s3),
          ExcludeSemantics(
            child: Wrap(
              spacing: context.space.s4,
              runSpacing: context.space.s1,
              children: [
                _Legend(mark: Container(width: 12, height: 2, color: c.chart1), label: 'Moisture'),
                _Legend(
                  mark: Container(width: 12, height: 2, color: c.chartThreshold),
                  label: 'Trigger ${Fmt.decimal(AppConfig.irrigationTriggerPct)}%',
                ),
                _Legend(
                  mark: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.chart1, width: 2)),
                  ),
                  label: 'Watered',
                ),
              ],
            ),
          ),
          SizedBox(height: context.space.s3),
          switch (history) {
            AsyncValue(:final SensorHistory value) => MoistureChart(
                points: value.points,
                trigger: AppConfig.irrigationTriggerPct,
                wateredAt: starts,
                height: 200,
                showDates: _hours > 24,
              ),
            AsyncError() => SizedBox(
                height: 200,
                child: Center(child: Text('The chart could not load. Pull down to retry.', style: context.type.bodySm)),
              ),
            _ => SkeletonBox(height: 200, radius: context.shape.radiusMd),
          },
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.mark, required this.label});

  final Widget mark;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          SizedBox(width: context.space.s1 + 2),
          Text(label, style: context.type.caption.copyWith(color: context.colors.textTertiary)),
        ],
      );
}

class _WhatIfCard extends ConsumerStatefulWidget {
  const _WhatIfCard({required this.field, required this.start});

  final Field field;
  final double? start;

  @override
  ConsumerState<_WhatIfCard> createState() => _WhatIfCardState();
}

class _WhatIfCardState extends ConsumerState<_WhatIfCard> {
  static const double _min = 5;
  static const double _max = 50;

  /// Shown while dragging.
  double? _dragging;

  /// Sent to the backend (on release).
  int? _asked;

  int get _initial => (widget.start ?? AppConfig.irrigationTriggerPct).clamp(_min, _max).round();

  @override
  Widget build(BuildContext context) {
    final asked = _asked ?? _initial;
    final shown = (_dragging ?? asked.toDouble()).round();
    final result = ref.watch(whatIfAdviceProvider((fieldId: widget.field.id, moisture: asked)));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardHeader(title: 'What if', subtitle: 'Try another moisture level'),
          SizedBox(height: context.space.s3),
          Row(
            children: [
              Expanded(child: Text('Soil moisture', style: context.type.bodySm)),
              Text.rich(TextSpan(children: [
                TextSpan(text: '$shown', style: context.type.statSm),
                TextSpan(text: '%', style: context.type.statUnit.copyWith(color: context.colors.textTertiary)),
              ])),
            ],
          ),
          Slider(
            value: shown.toDouble(),
            min: _min,
            max: _max,
            divisions: (_max - _min).round(),
            label: '$shown%',
            semanticFormatterCallback: (v) => '${v.round()} percent soil moisture',
            onChanged: (v) => setState(() => _dragging = v),
            onChangeEnd: (v) => setState(() {
              _dragging = null;
              _asked = v.round();
            }),
          ),
          _WhatIfResult(result: result, moisture: asked),
        ],
      ),
    );
  }
}

class _WhatIfResult extends StatelessWidget {
  const _WhatIfResult({required this.result, required this.moisture});

  final AsyncValue<IrrigationAdvice> result;
  final int moisture;

  @override
  Widget build(BuildContext context) {
    final a = result.value;
    final gap = moisture - AppConfig.irrigationTriggerPct;
    final gapText = gap == 0
        ? 'At the trigger'
        : '${Fmt.decimal(gap.abs())} ${gap.abs() == 1 ? 'pt' : 'pts'} ${gap > 0 ? 'above' : 'below'} the trigger';
    final (tone, title, detail) = switch (result) {
      AsyncError() => (Tone.neutral, 'Could not check', 'Try again in a moment.'),
      _ when a == null => (Tone.neutral, 'Checking…', gapText),
      _ when a.irrigate => (Tone.warning, 'Irrigate ${Fmt.decimal(a.waterMm)} mm', gapText),
      _ => (Tone.success, 'No irrigation needed', gapText),
    };
    return Semantics(
      liveRegion: true,
      child: AnimatedOpacity(
        duration: context.motion.micro,
        opacity: result.isLoading && a != null ? 0.6 : 1,
        child: Container(
          padding: EdgeInsets.all(context.space.s3),
          decoration: BoxDecoration(color: context.colors.subtle, borderRadius: context.shape.controlRadius),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: EdgeInsets.only(top: context.space.s1 + 2), child: StatusDot(tone: tone)),
              SizedBox(width: context.space.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.type.bodyStrong),
                    Text(detail, style: context.type.bodySm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardHeader(title: title),
            SizedBox(height: context.space.s2),
            Text(message, style: context.type.bodySm)
          ],
        ),
      );
}
