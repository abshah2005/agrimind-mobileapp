import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/async/ref_x.dart';
import '../../../core/config/app_config.dart';
import '../../../core/error/result.dart';
import '../../../core/prefs/local_prefs.dart';
import '../../../core/time/day_key.dart';
import '../../fields/fields.dart';
import '../data/irrigation_repository.dart';
import '../models/irrigation_advice.dart';
import '../models/policy_result.dart';
import '../models/weather_forecast.dart';

/// Current advice for a field; follows the live reading, so it refreshes with it.
final irrigationAdviceProvider = FutureProvider.autoDispose.family<IrrigationAdvice, int>((ref, fieldId) async {
  ref.refreshEvery(AppConfig.livePollInterval * 2);
  return (await ref.watch(irrigationRepositoryProvider).advice(fieldId)).getOrThrow();
});

/// "What if the soil were at [moisture]%?" for a field. Asked only when the farmer lets go of
/// the slider, so dragging does not fire a request per pixel.
final whatIfAdviceProvider =
    FutureProvider.autoDispose.family<IrrigationAdvice, ({int fieldId, int moisture})>((ref, args) async {
  final repo = ref.watch(irrigationRepositoryProvider);
  return (await repo.advice(args.fieldId, whatIfMoisture: args.moisture.toDouble())).getOrThrow();
});

/// Forecast for a field's location. The backend caches it for 3 h, so it is not polled.
final fieldWeatherProvider = FutureProvider.autoDispose.family<WeatherForecast, int>((ref, fieldId) async {
  return (await ref.watch(irrigationRepositoryProvider).weather(fieldId)).getOrThrow();
});

/// When the field's pump started recently (chart "Watered" marks), from the shared field events.
final pumpStartsProvider = Provider.autoDispose.family<List<DateTime>, int>((ref, fieldId) {
  final events = ref.watch(fieldEventsProvider(fieldId)).value ?? const <FieldEvent>[];
  return [
    for (final e in events)
      if (e.kind == 'start' && !(e.run?.cancelled ?? false)) e.time
  ];
});

/// Policy comparison. Changes only when models are retrained, so it is kept for the session.
final policyResultsProvider = FutureProvider<List<PolicyResult>>((ref) async {
  return (await ref.watch(irrigationRepositoryProvider).policyResults()).getOrThrow();
});

/// Whether the farmer chose "Skip today" for a field's irrigation. Resets at Pakistan midnight
/// (it is stored with the day it was set). Shared by Home and Irrigation.
class SkipTodayController extends Notifier<bool> {
  SkipTodayController(this.fieldId);
  final int fieldId;

  @override
  bool build() {
    final today = ref.watch(todayProvider);
    return ref.watch(localPrefsProvider).irrigationSkippedOn(fieldId) == today.value;
  }

  Future<void> set(bool skipped) async {
    state = skipped;
    await ref.read(localPrefsProvider).setIrrigationSkippedOn(fieldId, skipped ? ref.read(todayProvider).value : null);
  }
}

final skipTodayProvider = NotifierProvider.family<SkipTodayController, bool, int>(SkipTodayController.new);
