import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/async/ref_x.dart';
import '../../../core/config/app_config.dart';
import '../../../core/error/result.dart';
import '../data/irrigation_repository.dart';
import '../models/irrigation_advice.dart';
import '../models/weather_forecast.dart';

/// Current advice for a field; follows the live reading, so it refreshes with it.
final irrigationAdviceProvider = FutureProvider.autoDispose.family<IrrigationAdvice, int>((ref, fieldId) async {
  ref.refreshEvery(AppConfig.livePollInterval * 2);
  return (await ref.watch(irrigationRepositoryProvider).advice(fieldId)).getOrThrow();
});

/// Forecast for a field's location. The backend caches it for 3 h, so it is not polled.
final fieldWeatherProvider = FutureProvider.autoDispose.family<WeatherForecast, int>((ref, fieldId) async {
  return (await ref.watch(irrigationRepositoryProvider).weather(fieldId)).getOrThrow();
});
