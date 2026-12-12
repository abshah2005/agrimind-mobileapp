import 'package:flutter/foundation.dart';

enum StageStatus {
  past,
  due,
  upcoming;

  static StageStatus parse(String raw) => switch (raw) {
        'past' => StageStatus.past,
        'due' => StageStatus.due,
        _ => StageStatus.upcoming,
      };
}

/// One dose for the whole field, in kg of product.
@immutable
class FertilizerStage {
  const FertilizerStage({
    required this.name,
    required this.day,
    required this.daysLeft,
    required this.status,
    required this.ureaKg,
    required this.sspKg,
    required this.mopKg,
    required this.totalKg,
  });

  final String name;

  /// Crop day the dose is due on.
  final int day;
  final int daysLeft;
  final StageStatus status;
  final double ureaKg;
  final double sspKg;
  final double mopKg;
  final double totalKg;
}

/// The plan compared with the farmer's fertilizer quota, or why that could not be read.
@immutable
class FertilizerQuotaCheck {
  const FertilizerQuotaCheck({
    this.remainingKg,
    this.quotaKg,
    this.seasonWithinQuota,
    this.nextStageWithinQuota,
    this.error,
  });

  final int? remainingKg;
  final int? quotaKg;
  final bool? seasonWithinQuota;
  final bool? nextStageWithinQuota;
  final String? error;

  bool get available => error == null && remainingKg != null;
}

/// Fertilizer guideline for a crop at its age on a field of a given size.
@immutable
class FertilizerPlan {
  const FertilizerPlan({
    required this.crop,
    required this.cropDay,
    required this.areaAcre,
    required this.nitrogenPerAcre,
    required this.phosphorusPerAcre,
    required this.potassiumPerAcre,
    required this.stages,
    required this.seasonTotalKg,
    required this.source,
    this.next,
    this.quota,
  });

  final String crop;
  final int cropDay;
  final double areaAcre;

  /// Nutrients per acre, kg: N, P2O5, K2O.
  final int nitrogenPerAcre;
  final int phosphorusPerAcre;
  final int potassiumPerAcre;
  final List<FertilizerStage> stages;
  final FertilizerStage? next;
  final double seasonTotalKg;
  final String source;
  final FertilizerQuotaCheck? quota;
}
