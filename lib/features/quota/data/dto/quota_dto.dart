import '../../../../core/network/json.dart';

/// Wire format of `QuotaOut` (GET /quota/{farmer_address}).
class QuotaDto {
  const QuotaDto({required this.season, required this.seasonLabel, required this.water, required this.fertilizer});

  factory QuotaDto.fromJson(Json json) {
    final w = json.obj('water');
    final f = json.obj('fertilizer');
    return QuotaDto(
      season: json.intOrNull('season') ?? 0,
      seasonLabel: json.strOrNull('season_label') ?? '',
      water: (
        quota: w.integer('quota_litres'),
        used: w.integer('used_litres'),
        remaining: w.integer('remaining_litres'),
        usedPercent: w.dblOrNull('used_percent') ?? 0,
      ),
      fertilizer: (
        quota: f.integer('quota_kg'),
        used: f.integer('used_kg'),
        remaining: f.integer('remaining_kg'),
        usedPercent: f.dblOrNull('used_percent') ?? 0,
      ),
    );
  }

  final int season;
  final String seasonLabel;
  final ({int quota, int used, int remaining, double usedPercent}) water;
  final ({int quota, int used, int remaining, double usedPercent}) fertilizer;
}
