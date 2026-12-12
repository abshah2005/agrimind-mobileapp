import '../../models/season_quota.dart';
import '../dto/quota_dto.dart';

extension QuotaDtoMapper on QuotaDto {
  SeasonQuota toModel() {
    QuotaUsage u(({int quota, int used, int remaining, double usedPercent}) r) =>
        QuotaUsage(quota: r.quota, used: r.used, remaining: r.remaining, usedPercent: r.usedPercent);
    return SeasonQuota(season: season, seasonLabel: seasonLabel, water: u(water), fertilizer: u(fertilizer));
  }
}
