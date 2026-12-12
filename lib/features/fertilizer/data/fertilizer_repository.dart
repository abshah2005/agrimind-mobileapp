import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/fertilizer_plan.dart';
import 'dto/fertilizer_dto.dart';
import 'mappers/fertilizer_mapper.dart';

class FertilizerRepository {
  FertilizerRepository(this._dio);

  final Dio _dio;

  /// Guideline doses for a crop at [cropDay] on [areaAcre]. With [farmerAddress], the backend
  /// also compares the plan with that farmer's fertilizer quota.
  Future<Result<FertilizerPlan>> plan({
    required String crop,
    required int cropDay,
    required double areaAcre,
    String? farmerAddress,
  }) =>
      guardRequest(() async {
        final res = await _dio.get<Object?>('/fertilizer-advice', queryParameters: {
          'crop': crop,
          'crop_day': cropDay,
          'area_acre': areaAcre,
          if (farmerAddress != null) 'farmer_address': farmerAddress,
        });
        return FertilizerAdviceDto.fromJson(asJson(res.data)).toModel();
      });
}

final fertilizerRepositoryProvider = Provider<FertilizerRepository>(
  (ref) => FertilizerRepository(ref.watch(dioProvider)),
);
