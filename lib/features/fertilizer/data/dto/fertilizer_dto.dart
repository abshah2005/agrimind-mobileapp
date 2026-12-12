import '../../../../core/network/json.dart';

typedef StageDto = ({
  String name,
  int day,
  int daysLeft,
  String status,
  double ureaKg,
  double sspKg,
  double mopKg,
  double totalKg,
});

StageDto _stage(Json s) => (
      name: s.str('name'),
      day: s.integer('day'),
      daysLeft: s.intOrNull('days_left') ?? 0,
      status: s.str('status'),
      ureaKg: s.dblOrNull('urea_kg') ?? 0,
      sspKg: s.dblOrNull('ssp_kg') ?? 0,
      mopKg: s.dblOrNull('mop_kg') ?? 0,
      totalKg: s.dblOrNull('total_kg') ?? 0,
    );

/// Wire format of `FertilizerAdviceOut` (GET /fertilizer-advice).
class FertilizerAdviceDto {
  const FertilizerAdviceDto({
    required this.crop,
    required this.cropDay,
    required this.areaAcre,
    required this.n,
    required this.p2o5,
    required this.k2o,
    required this.stages,
    required this.seasonTotalKg,
    required this.source,
    this.next,
    this.quota,
  });

  factory FertilizerAdviceDto.fromJson(Json json) {
    final nutrients = json.obj('nutrients_per_acre');
    final next = json.objOrNull('next');
    return FertilizerAdviceDto(
      crop: json.str('crop'),
      cropDay: json.integer('crop_day'),
      areaAcre: json.dbl('area_acre'),
      n: nutrients.intOrNull('N') ?? 0,
      p2o5: nutrients.intOrNull('P2O5') ?? 0,
      k2o: nutrients.intOrNull('K2O') ?? 0,
      stages: [for (final s in json.objList('stages')) _stage(s)],
      next: next == null ? null : _stage(next),
      seasonTotalKg: json.dblOrNull('season_total_kg') ?? 0,
      source: json.strOrNull('source') ?? '',
      quota: json.objOrNull('quota'),
    );
  }

  final String crop;
  final int cropDay;
  final double areaAcre;
  final int n;
  final int p2o5;
  final int k2o;
  final List<StageDto> stages;
  final StageDto? next;
  final double seasonTotalKg;
  final String source;

  /// `FertilizerQuotaOut`: either the comparison or `{code, error}`.
  final Json? quota;
}
