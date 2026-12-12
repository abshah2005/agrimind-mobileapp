import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:flutter_test/flutter_test.dart';

PolicyResult p(String name) => PolicyResult(policy: name, waterMm: 1, stressDays: 0, wastedMm: 0, savingPct: 0);

void main() {
  test('policy names map to kinds and display names', () {
    expect(p('LSTM policy').kind, PolicyKind.model);
    expect(p('LSTM policy').displayName, 'LSTM model');
    expect(p('Expert rule').kind, PolicyKind.rule);
    expect(p('Rule (expert)').kind, PolicyKind.rule);
    expect(p('Fixed 30 mm / 5 days').kind, PolicyKind.fixed);
    expect(p('Fixed 30 mm / 5 days').displayName, 'Fixed schedule');
    expect(p('Something new').displayName, 'Something new');
  });

  test('in use follows the advice method', () {
    expect(p('LSTM policy').isInUse('lstm'), isTrue);
    expect(p('LSTM policy').isInUse('rule'), isFalse);
    expect(p('Expert rule').isInUse('rule'), isTrue);
    expect(p('Fixed 30 mm / 5 days').isInUse('rule'), isFalse);
  });
}
