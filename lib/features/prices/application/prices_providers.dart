import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../data/prices_repository.dart';
import '../models/price_forecast.dart';

/// Price outlook for a crop. Mandi prices change once a day, so this is cached while in use.
final priceForecastProvider = FutureProvider.autoDispose.family<PriceForecast, String>((ref, crop) async {
  return (await ref.watch(pricesRepositoryProvider).forecast(crop)).getOrThrow();
});
