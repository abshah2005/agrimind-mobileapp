import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/price_backtest.dart';
import '../models/price_forecast.dart';
import '../models/price_history.dart';
import 'dto/price_forecast_dto.dart';
import 'mappers/price_mapper.dart';

/// Mandi prices (AMIS Punjab, synced daily by the backend), forecasts and their backtest.
/// Crops are catalogue keys ("Cabbage", "GreenChilli"), the same as `Field.crop`.
class PricesRepository {
  PricesRepository(this._dio);

  final Dio _dio;

  Future<Result<List<String>>> crops() => guardRequest(() async {
        final res = await _dio.get<Object?>('/crops');
        return [for (final c in (asJson(res.data)['crops'] as List<dynamic>? ?? const [])) c as String];
      });

  Future<Result<PriceForecast>> forecast(String crop) => guardRequest(() async {
        final res = await _dio.get<Object?>('/predict-price', queryParameters: {'crop': crop});
        return PriceForecastDto.fromJson(asJson(res.data)).toModel();
      });

  /// The last [days] trading days of prices.
  Future<Result<PriceHistory>> history(String crop, {required int days}) => guardRequest(() async {
        final res = await _dio.get<Object?>('/price-history', queryParameters: {'crop': crop, 'days': days});
        return PriceHistoryDto.fromJson(asJson(res.data)).toModel();
      });

  /// Backtest of the forecasting methods for [crop]; null when no training run covered it.
  Future<Result<PriceBacktest?>> backtest(String crop) => guardRequest(() async {
        final res = await _dio.get<Object?>('/model-results');
        for (final r in asJson(res.data).objList('price')) {
          if (r.strOrNull('crop') == crop) return PriceBacktestDto.fromJson(r).toModel();
        }
        return null;
      });

  /// When the backend last synced prices from the market (null = never).
  Future<Result<DateTime?>> lastSync() => guardRequest(() async {
        final res = await _dio.get<Object?>('/price-data/status');
        return asJson(res.data).dateTimeOrNull('last_sync_at');
      });
}

final pricesRepositoryProvider = Provider<PricesRepository>((ref) => PricesRepository(ref.watch(dioProvider)));
