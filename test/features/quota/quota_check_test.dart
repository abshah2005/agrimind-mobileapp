import 'package:agrimind/features/quota/application/quota_check.dart';
import 'package:agrimind/features/quota/quota.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const water = QuotaUsage(quota: 9000000, used: 2080000, remaining: 6920000, usedPercent: 23.1);

  test('within quota: what is left and its share', () {
    final c = checkAmount(water, 50000);
    expect(c.fits, isTrue);
    expect(c.leftAfter, 6870000);
    expect(c.leftPercent, closeTo(76.3, 0.1));
    expect(c.overBy, 0);
  });

  test('over quota by the difference', () {
    final c = checkAmount(water, 7000000);
    expect(c.fits, isFalse);
    expect(c.overBy, 80000);
    expect(c.leftAfter, 0);
  });

  test('exactly the remaining amount fits', () => expect(checkAmount(water, 6920000).fits, isTrue));

  test('litres to mm over a field', () {
    // 2.5 acres × 4046.86 L per mm-acre = 10117 L per mm.
    expect(litresToMm(50585, 2.5), closeTo(5.0, 0.01));
    expect(litresToMm(100, 0), 0);
  });

  test('waterings at the average run', () {
    expect(waterings(6920000, [400000, 403950, 399600]), 17);
    expect(waterings(6920000, []), isNull);
    expect(waterings(6920000, [0]), isNull);
  });

  test('ledger short hash', () {
    final r = LedgerRecord(
      kind: LedgerKind.water,
      time: DateTime.utc(2026),
      detail: '',
      txHash: '0x5FbDB2315678afecb367f032d93F642f64180aa3',
    );
    expect(r.shortHash, '0x5FbDB2…0aa3');
  });
}
