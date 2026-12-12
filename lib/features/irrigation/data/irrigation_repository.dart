import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/irrigation_advice.dart';
import '../models/policy_result.dart';
import '../models/weather_forecast.dart';
import 'dto/irrigation_dto.dart';
import 'mappers/irrigation_mapper.dart';

class IrrigationRepository {
  IrrigationRepository(this._dio);

  final Dio _dio;

  /// Live advice for a field. [whatIfMoisture] asks "what if the soil were at X%" (what-if planner).
  Future<Result<IrrigationAdvice>> advice(int fieldId, {double? whatIfMoisture}) => guardRequest(() async {
        final res = await _dio.get<Object?>(
          '/fields/$fieldId/irrigation-advice',
          queryParameters: {if (whatIfMoisture != null) 'soil_moisture': whatIfMoisture},
        );
        return IrrigationAdviceDto.fromJson(asJson(res.data)).toModel();
      });

  Future<Result<WeatherForecast>> weather(int fieldId) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId/weather');
        return WeatherDto.fromJson(asJson(res.data)).toModel();
      });

  /// When the field's pump started recently (pump `start` events), for the "Watered" marks.
  Future<Result<List<DateTime>>> pumpStarts(int fieldId) => guardRequest(() async {
        final res = await _dio.get<Object?>('/fields/$fieldId/events', queryParameters: {'limit': 100});
        return [
          for (final e in asJson(res.data).objList('items'))
            if (e.strOrNull('kind') == 'start') e.dateTime('ts'),
        ];
      });

  /// Simulated-season comparison of the irrigation policies (model, rule, fixed schedule).
  Future<Result<List<PolicyResult>>> policyResults() => guardRequest(() async {
        final res = await _dio.get<Object?>('/model-results');
        return [for (final p in asJson(res.data).objList('irrigation')) PolicyResultDto.fromJson(p).toModel()];
      });
}

final irrigationRepositoryProvider = Provider<IrrigationRepository>(
  (ref) => IrrigationRepository(ref.watch(dioProvider)),
);
