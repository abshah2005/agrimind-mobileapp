import 'package:agrimind/core/time/day_key.dart';
import 'package:agrimind/features/fields/application/field_edit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  final f = field();

  test('an untouched draft has no changes and equals the field', () {
    final d = FieldDraft.of(f);
    expect(fieldChanges(f, d), isEmpty);
    expect(d, FieldDraft.of(f));
  });

  test('only what changed is sent, with API names', () {
    final d = FieldDraft.of(f)
        .copyWith(name: '  Canal plot ', crop: 'Carrot', areaAcre: '3', sownOn: DayKey.parse('2026-10-25'));
    expect(fieldChanges(f, d), {'name': 'Canal plot', 'crop': 'Carrot', 'area_acre': 3.0, 'sown_on': '2026-10-25'});
  });

  test('2.50 acres is the same size as 2.5', () {
    expect(fieldChanges(f, FieldDraft.of(f).copyWith(areaAcre: '2.50')), isEmpty);
  });

  test('latitude and longitude always travel together', () {
    final d = FieldDraft.of(f).copyWith(latitude: '31.4504', longitude: '74.2412');
    expect(fieldChanges(f, d), {'latitude': 31.4504, 'longitude': 74.2412});
  });

  test('clearing the place name and location sends nulls', () {
    final located = field();
    final withPlace = FieldDraft.of(located).copyWith(locationName: 'Raiwind');
    expect(fieldChanges(located, withPlace), {'location_name': 'Raiwind'});
    expect(fieldChanges(located, withPlace.copyWith(locationName: '   ')), isEmpty);
  });
}
