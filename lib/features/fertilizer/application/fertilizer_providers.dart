import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../auth/auth.dart';
import '../../fields/fields.dart';
import '../data/fertilizer_repository.dart';
import '../models/fertilizer_plan.dart';

/// The fertilizer plan for a field (its crop, age and size), checked against the signed-in
/// farmer's quota. Keyed by the field so a crop or size change refetches it.
final fertilizerPlanProvider = FutureProvider.autoDispose.family<FertilizerPlan, Field>((ref, field) async {
  final address = ref.watch(currentUserProvider)?.farmerAddress;
  final result = await ref.watch(fertilizerRepositoryProvider).plan(
        crop: field.crop,
        cropDay: field.cropDay,
        areaAcre: field.areaAcre,
        farmerAddress: address,
      );
  return result.getOrThrow();
});
