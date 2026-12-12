import 'package:agrimind/features/prices/data/dto/price_forecast_dto.dart';
import 'package:agrimind/features/prices/data/mappers/price_mapper.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('forecast with model info and selling window', () {
    final f = PriceForecastDto.fromJson({
      'crop': 'Cabbage',
      'last_known_price': 9250,
      'last_known_date': '2026-12-10',
      'forecast_price': 9250,
      'forecast_date': '2026-12-19',
      'horizon_trading_days': 7,
      'range_low': 7148,
      'range_high': 12424,
      'unit': 'Rs per 100 kg',
      'source': 'AMIS Punjab, Lahore average',
      'data_age_days': 1,
      'method': 'naive',
      'note': '',
      'typical_error_rs': 1002,
      'path': [
        {'date': '2026-12-11', 'median': 9250, 'low': 8800, 'high': 9700},
      ],
      'model': {'type': 'naive', 'label': 'Price stays the same', 'registered': false, 'backtest_picp80': 0.87},
      'selling_window': {
        'status': 'sell_now',
        'advice_as_of_data': 'sell_now',
        'days_ahead': 0,
        'expected_net_price': 9250,
        'low_case_net_price': 8800,
        'message': 'No day in the next week is likely to pay more.',
        'message_ur': 'Abhi bechein.',
        'sell_on': null,
        'storage_loss_assumed': true,
        'storage_loss_per_day_pct': 1.5,
        'withheld_reason': null,
      },
    }).toModel();
    expect(f.forecastDate.value, '2026-12-19');
    expect(f.model.isNaive, isTrue);
    expect(f.model.backtestPicp80, 0.87);
    expect(f.sellingWindow.advice, SellAdvice.sellNow);
    expect(f.sellingWindow.storageLossPerDayPct, 1.5);
    expect(f.change, 0);
  });

  test('history points', () {
    final h = PriceHistoryDto.fromJson({
      'crop': 'Cabbage',
      'unit': 'Rs per 100 kg',
      'points': [
        {'date': '2026-12-09', 'price': 9100},
        {'date': '2026-12-10', 'price': 9250},
      ],
    }).toModel();
    expect(h.points.last.price, 9250);
    expect(h.points.first.date.value, '2026-12-09');
  });

  test('backtest rows', () {
    final b = PriceBacktestDto.fromJson({
      'crop': 'Cabbage',
      'run': 'r1',
      'data_end_date': '2026-12-01',
      'chosen': 'naive',
      'reason': 'r',
      'served': 'naive',
      'served_id': null,
      'models': [
        {
          'model_type': 'lstm',
          'mase': 1.045,
          'mae': 900,
          'rmse': 1,
          'smape': 1,
          'directional_accuracy': 0.55,
          'picp80': 0.8,
          'mpiw': 1,
          'mae_day7': 987,
          'selling_regret': 12,
          'selling_regret_sell_now': 10,
          'folds': 5,
        },
      ],
    }).toModel();
    expect(b.models.single.displayName, 'LSTM');
    expect(b.models.single.maeDay7, 987);
  });
}
