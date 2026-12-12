import 'package:agrimind/core/ui/tone.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/prices/application/price_wording.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('sellWording', () {
    test('sell now with the assumed storage loss', () {
      final w = sellWording(forecast());
      expect(w.title, 'Sell now');
      expect(w.tone, Tone.success);
      expect(w.paragraph,
          'No better day this week. Storage loss is assumed at 1.5% a day and not yet checked in the field.');
    });

    test('wait names the day',
        () => expect(sellWording(forecast(sell: SellAdvice.wait)).title, 'Wait, sell around 14 Dec'));

    test('withheld is a warning', () {
      final w = sellWording(forecast(sell: SellAdvice.withheld));
      expect(w.title, 'Advice withheld');
      expect(w.tone, Tone.warning);
    });
  });

  test('changeWording', () {
    expect(changeWording(0), ('No change', Tone.neutral));
    expect(changeWording(450), ('Up Rs 450', Tone.success));
    expect(changeWording(-1200), ('Down Rs 1,200', Tone.danger));
  });

  test('vsBaselineWording', () {
    expect(vsBaselineWording(null).$1, '–');
    expect(vsBaselineWording(1.0), ('Same', Tone.neutral));
    expect(vsBaselineWording(0.95), ('5.0% better', Tone.success));
    expect(vsBaselineWording(1.045), ('4.5% worse', Tone.warning));
    expect(vsBaselineWording(1.12), ('12% worse', Tone.warning));
    expect(vsBaselineWording(1.61), ('61% worse', Tone.danger));
  });

  test('reliabilityVerdict', () {
    const naive = PriceBacktest(crop: 'Cabbage', served: 'naive', models: []);
    expect(reliabilityVerdict(naive), 'No model beat assuming the price stays the same, so the app uses that.');
    const lstm = PriceBacktest(crop: 'Cabbage', served: 'lstm', models: [PriceModelScore(type: 'lstm', folds: 5)]);
    expect(reliabilityVerdict(lstm), 'LSTM did best on past data, so the app uses it.');
  });

  test('scoreDetail', () {
    expect(scoreDetail(const PriceModelScore(type: 'naive', folds: 5, maeDay7: 1002, picp80: 0.87)),
        'Typical miss on day 7 · 87% in range');
    expect(scoreDetail(const PriceModelScore(type: 'gru', folds: 5, maeDay7: 1014, directionalAccuracy: 0.55)),
        'Rs 1,014 miss · 55% direction right');
  });

  test('cropDisplayName', () {
    expect(cropDisplayName('GreenChilli'), 'Green chilli');
    expect(cropDisplayName('Cabbage'), 'Cabbage');
  });

  test('perUnit drops the currency', () => expect(forecast().perUnit, 'per 100 kg'));
}
