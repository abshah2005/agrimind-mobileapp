import 'package:agrimind/features/fertilizer/data/dto/fertilizer_dto.dart';
import 'package:agrimind/features/fertilizer/data/mappers/fertilizer_mapper.dart';
import 'package:agrimind/features/fertilizer/fertilizer.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> stage(String name, int day, String status) => {
      'name': name,
      'day': day,
      'days_left': 0,
      'status': status,
      'urea_kg': 138,
      'ssp_kg': 0,
      'mop_kg': 0,
      'total_kg': 138,
    };

void main() {
  final base = <String, dynamic>{
    'crop': 'Cabbage',
    'crop_day': 52,
    'area_acre': 2.5,
    'nutrients_per_acre': {'N': 50, 'P2O5': 25, 'K2O': 25},
    'stages': [stage('Basal', 0, 'past'), stage('Top dressing', 28, 'past')],
    'next': null,
    'season_total_kg': 763.0,
    'source': 'Guideline.',
  };

  test('plan with a quota comparison', () {
    final plan = FertilizerAdviceDto.fromJson({
      ...base,
      'quota': {'remaining_kg': 450, 'quota_kg': 600, 'season_within_quota': false, 'next_stage_kg': null},
    }).toModel();
    expect(plan.nitrogenPerAcre, 50);
    expect(plan.stages.map((s) => s.status), [StageStatus.past, StageStatus.past]);
    expect(plan.next, isNull);
    expect(plan.quota!.available, isTrue);
    expect(plan.quota!.seasonWithinQuota, isFalse);
  });

  test('quota that could not be read', () {
    final plan = FertilizerAdviceDto.fromJson({
      ...base,
      'quota': {'code': 'LEDGER_UNAVAILABLE', 'error': 'The ledger is not reachable.'},
    }).toModel();
    expect(plan.quota!.available, isFalse);
  });

  test('no quota object at all', () => expect(FertilizerAdviceDto.fromJson(base).toModel().quota, isNull));
}
