import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/price_forecast.dart';
import 'dto/price_forecast_dto.dart';
import 'mappers/price_mapper.dart';

class PricesRepository {
  PricesRepository(this._dio);

  final Dio _dio;

  /// [crop] is the catalogue key ("Cabbage", "GreenChilli"), the same as `Field.crop`.
  Future<Result<PriceForecast>> forecast(String crop) => guardRequest(() async {
        final res = await _dio.get<Object?>('/predict-price', queryParameters: {'crop': crop});
        return PriceForecastDto.fromJson(asJson(res.data)).toModel();
      });
}

final pricesRepositoryProvider = Provider<PricesRepository>((ref) => PricesRepository(ref.watch(dioProvider)));
