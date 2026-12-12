import '../../../../core/network/json.dart';
import '../../models/fertilizer_plan.dart';
import '../dto/fertilizer_dto.dart';

FertilizerStage _stage(StageDto s) => FertilizerStage(
      name: s.name,
      day: s.day,
      daysLeft: s.daysLeft,
      status: StageStatus.parse(s.status),
      ureaKg: s.ureaKg,
      sspKg: s.sspKg,
      mopKg: s.mopKg,
      totalKg: s.totalKg,
    );

extension FertilizerAdviceDtoMapper on FertilizerAdviceDto {
  FertilizerPlan toModel() {
    final q = quota;
    return FertilizerPlan(
      crop: crop,
      cropDay: cropDay,
      areaAcre: areaAcre,
      nitrogenPerAcre: n,
      phosphorusPerAcre: p2o5,
      potassiumPerAcre: k2o,
      stages: [for (final s in stages) _stage(s)],
      next: next == null ? null : _stage(next!),
      seasonTotalKg: seasonTotalKg,
      source: source,
      quota: q == null
          ? null
          : FertilizerQuotaCheck(
              remainingKg: q.intOrNull('remaining_kg'),
              quotaKg: q.intOrNull('quota_kg'),
              seasonWithinQuota: q.boolOrNull('season_within_quota'),
              nextStageWithinQuota: q.boolOrNull('next_stage_within_quota'),
              error: q.strOrNull('error'),
            ),
    );
  }
}
