import 'package:agrimind/core/time/day_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DayKey.parse', () {
    test('round-trips yyyy-MM-dd', () => expect(DayKey.parse('2026-12-11').value, '2026-12-11'));
    test('rejects other formats', () {
      expect(() => DayKey.parse('11/12/2026'), throwsFormatException);
      expect(() => DayKey.parse('2026-1-5'), throwsFormatException);
      expect(() => DayKey.parse(''), throwsFormatException);
    });
    test('rejects impossible dates', () {
      expect(() => DayKey.parse('2026-02-30'), throwsFormatException);
      expect(() => DayKey.parse('2026-13-01'), throwsFormatException);
    });
    test('accepts a leap day', () => expect(DayKey.parse('2028-02-29').day, 29));
  });

  group('Pakistan time', () {
    test('an evening UTC instant is the next Pakistan day', () {
      // 20:30 UTC on 10 Dec = 01:30 PKT on 11 Dec.
      expect(DayKey.ofInstant(DateTime.utc(2026, 12, 10, 20, 30)).value, '2026-12-11');
    });
    test('a morning UTC instant is the same Pakistan day', () {
      expect(DayKey.ofInstant(DateTime.utc(2026, 12, 11, 3)).value, '2026-12-11');
    });
    test('hm shows Pakistan wall-clock time', () => expect(PkTime.hm(DateTime.utc(2026, 12, 11, 11, 59)), '16:59'));
  });

  group('labels', () {
    final d = DayKey.parse('2026-12-11');
    test('long', () => expect(d.longLabel, 'Friday 11 Dec'));
    test('short', () => expect(d.shortLabel, '11 Dec'));
    test('weekday', () => expect(d.weekdayShort, 'Fri'));
  });

  group('arithmetic', () {
    test('addDays crosses months and years', () {
      expect(DayKey.parse('2026-12-31').addDays(1).value, '2027-01-01');
      expect(DayKey.parse('2026-03-01').addDays(-1).value, '2026-02-28');
    });
    test('daysUntil', () => expect(DayKey.parse('2026-12-01').daysUntil(DayKey.parse('2026-12-11')), 10));
    test('equality and ordering', () {
      expect(DayKey.parse('2026-12-11'), DayKey.parse('2026-12-11'));
      expect(DayKey.parse('2026-12-10').compareTo(DayKey.parse('2026-12-11')), lessThan(0));
    });
  });
}
