import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/format/fmt.dart';
import '../../../core/ui/tone.dart';
import '../../fields/fields.dart';
import '../../irrigation/irrigation.dart';
import '../../prices/prices.dart';

enum TodayAction { startIrrigation, seePrices, sensorHelp }

/// One row of the "To do today" card.
@immutable
class TodayTask {
  const TodayTask({required this.tone, required this.title, required this.detail, this.action});

  final Tone tone;
  final String title;
  final String detail;
  final TodayAction? action;

  @override
  bool operator ==(Object other) =>
      other is TodayTask &&
      other.tone == tone &&
      other.title == title &&
      other.detail == detail &&
      other.action == action;

  @override
  int get hashCode => Object.hash(tone, title, detail, action);
}

/// Builds the home "To do today" list from what has loaded so far. Pure: each input may be
/// null while it loads or when it failed, and the card simply shows fewer rows.
List<TodayTask> buildTodayTasks({
  required Field field,
  IrrigationAdvice? advice,
  PriceForecast? forecast,
  bool irrigationSkipped = false,
}) {
  final tasks = <TodayTask>[];

  if (advice != null) {
    if (advice.irrigate && irrigationSkipped) {
      tasks.add(TodayTask(
        tone: Tone.neutral,
        title: 'Irrigation skipped today',
        detail: 'Advice was ${Fmt.decimal(advice.waterMm)} mm. You can undo this on the Irrigation tab.',
      ));
    } else if (advice.irrigate) {
      final m = advice.soilMoisture;
      final under = AppConfig.irrigationTriggerPct - m;
      final moisture = under > 0
          ? '${Fmt.decimal(m)}% moisture, ${Fmt.decimal(under)} pts under the trigger.'
          : '${Fmt.decimal(m)}% moisture.';
      final rain = advice.rainNext48hMm < 2
          ? 'No useful rain due.'
          : '${Fmt.decimal(advice.rainNext48hMm)} mm of rain due in 48 h.';
      tasks.add(TodayTask(
        tone: Tone.warning,
        title: 'Irrigate ${Fmt.decimal(advice.waterMm)} mm',
        detail: '$moisture $rain',
        action: TodayAction.startIrrigation,
      ));
    } else {
      tasks.add(TodayTask(
        tone: Tone.success,
        title: 'No irrigation needed',
        detail: advice.reason.isEmpty ? '${Fmt.decimal(advice.soilMoisture)}% moisture.' : advice.reason,
      ));
    }
  }

  if (forecast != null) {
    final window = forecast.sellingWindow;
    final crop = field.cropName.toLowerCase();
    final today = '${Fmt.rupees(forecast.lastKnownPrice)} per 100 kg.';
    switch (window.advice) {
      case SellAdvice.sellNow:
        tasks.add(TodayTask(
          tone: Tone.success,
          title: 'Sell $crop now',
          detail: '$today ${window.message}'.trim(),
          action: TodayAction.seePrices,
        ));
      case SellAdvice.wait:
        tasks.add(TodayTask(
          tone: Tone.info,
          title: window.daysAhead > 0
              ? 'Wait ${window.daysAhead} ${window.daysAhead == 1 ? 'day' : 'days'} to sell $crop'
              : 'Hold your $crop for now',
          detail: '$today ${window.message}'.trim(),
          action: TodayAction.seePrices,
        ));
      case SellAdvice.withheld:
        break; // No advice the backend trusts: the price card still shows the price.
    }
  }

  if (field.hasDevice && !field.deviceOnline) {
    tasks.add(const TodayTask(
      tone: Tone.warning,
      title: 'Sensor offline',
      detail: 'Readings are simulated until it reconnects.',
      action: TodayAction.sensorHelp,
    ));
  } else if (!field.hasDevice) {
    tasks.add(const TodayTask(
      tone: Tone.neutral,
      title: 'No sensor on this field',
      detail: 'Readings are simulated by AgriMind until a sensor is installed.',
    ));
  }

  return tasks;
}

/// Footnote under the "Rain, 48 h" tile.
String rainFootnote(double todayMm, double tomorrowMm) {
  const dry = 0.05;
  final t = todayMm >= dry;
  final n = tomorrowMm >= dry;
  if (!t && !n) return 'No rain expected';
  if (t && !n) return 'All of it today';
  if (!t && n) return 'All of it tomorrow';
  return '${Fmt.decimal(todayMm)} today, ${Fmt.decimal(tomorrowMm)} tomorrow';
}
