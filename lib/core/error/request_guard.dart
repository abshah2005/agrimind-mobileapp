import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../network/api_error_mapper.dart';
import 'app_exception.dart';
import 'result.dart';

/// Every repository future goes through this, so nothing above the data layer ever sees
/// a raw exception. Order matters: AppException first (a DTO parser may throw one on purpose).
Future<Result<T>> guardRequest<T>(Future<T> Function() request) async {
  try {
    return Success(await request());
  } on AppException catch (e) {
    return Failure(e);
  } on DioException catch (e) {
    return Failure(ApiErrorMapper.fromDio(e));
  } on FormatException catch (e, stack) {
    debugPrint('guardRequest: malformed response: $e\n$stack');
    return Failure(UnknownException('We received an unexpected response.', e));
  } catch (e, stack) {
    debugPrint('guardRequest caught: $e\n$stack');
    return Failure(UnknownException('We received an unexpected response.', e));
  }
}
