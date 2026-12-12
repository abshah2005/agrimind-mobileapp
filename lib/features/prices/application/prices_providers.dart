import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../fields/fields.dart';
import '../data/prices_repository.dart';
import '../models/price_backtest.dart';
import '../models/price_forecast.dart';
import '../models/price_history.dart';

/// Crops with prices. Fixed per backend version, so kept for the session.
final cropsProvider = FutureProvider<List<String>>((ref) async {
  return (await ref.watch(pricesRepositoryProvider).crops()).getOrThrow();
});

/// Price outlook for a crop. Mandi prices change once a day, so this is cached while in use.
final priceForecastProvider = FutureProvider.autoDispose.family<PriceForecast, String>((ref, crop) async {
  return (await ref.watch(pricesRepositoryProvider).forecast(crop)).getOrThrow();
});

final priceHistoryProvider =
    FutureProvider.autoDispose.family<PriceHistory, ({String crop, int days})>((ref, args) async {
  return (await ref.watch(pricesRepositoryProvider).history(args.crop, days: args.days)).getOrThrow();
});

final priceBacktestProvider = FutureProvider.autoDispose.family<PriceBacktest?, String>((ref, crop) async {
  return (await ref.watch(pricesRepositoryProvider).backtest(crop)).getOrThrow();
});

final priceLastSyncProvider = FutureProvider.autoDispose<DateTime?>((ref) async {
  return (await ref.watch(pricesRepositoryProvider).lastSync()).getOrThrow();
});

/// The crop the Prices tab shows. Follows the selected field's crop until the farmer picks
/// another one in the crop sheet.
class SelectedCropController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String crop) => state = crop;

  /// Back to the selected field's crop (Home's links to Prices are about the field).
  void followField() => state = null;
}

final pickedCropProvider = NotifierProvider<SelectedCropController, String?>(SelectedCropController.new);

final selectedCropProvider = Provider<String>((ref) {
  return ref.watch(pickedCropProvider) ?? ref.watch(selectedFieldProvider).value?.crop ?? 'Cabbage';
});

/// "GreenChilli" → "Green chilli" (the API sends catalogue keys).
String cropDisplayName(String key) {
  final words = key.split(RegExp(r'(?<=[a-z])(?=[A-Z])'));
  return [words.first, ...words.skip(1).map((w) => w.toLowerCase())].join(' ');
}
