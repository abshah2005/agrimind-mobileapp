import 'package:agrimind/core/ui/tone.dart';
import 'package:agrimind/features/home/application/today_tasks.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('irrigation row', () {
    test('irrigate: amount, moisture gap, rain and the start action', () {
      final tasks = buildTodayTasks(field: field(online: true), advice: advice());
      expect(tasks.first.title, 'Irrigate 40 mm');
      expect(tasks.first.detail, '23% moisture, 2 pts under the trigger. No useful rain due.');
      expect(tasks.first.tone, Tone.warning);
      expect(tasks.first.action, TodayAction.startIrrigation);
    });

    test('skipped today: neutral row, no action', () {
      final tasks = buildTodayTasks(field: field(online: true), advice: advice(), irrigationSkipped: true);
      expect(tasks.single.title, 'Irrigation skipped today');
      expect(tasks.single.tone, Tone.neutral);
      expect(tasks.single.action, isNull);
    });

    test('skip has no effect when no irrigation is advised', () {
      final tasks =
          buildTodayTasks(field: field(online: true), advice: advice(irrigate: false), irrigationSkipped: true);
      expect(tasks.single.title, 'No irrigation needed');
    });

    test('irrigate with rain due mentions it', () {
      final tasks = buildTodayTasks(field: field(online: true), advice: advice(rainToday: 4.2));
      expect(tasks.first.detail, endsWith('4.2 mm of rain due in 48 h.'));
    });

    test('above the trigger does not claim a gap', () {
      final tasks = buildTodayTasks(field: field(online: true), advice: advice(moisture: 27));
      expect(tasks.first.detail, startsWith('27% moisture. '));
    });

    test('no irrigation shows the backend reason, no action', () {
      final tasks = buildTodayTasks(field: field(online: true), advice: advice(irrigate: false, moisture: 31));
      expect(tasks.single.title, 'No irrigation needed');
      expect(tasks.single.detail, 'Soil moisture is fine for this crop stage.');
      expect(tasks.single.action, isNull);
      expect(tasks.single.tone, Tone.success);
    });
  });

  group('selling row', () {
    test('sell now', () {
      final tasks = buildTodayTasks(field: field(online: true), forecast: forecast());
      expect(tasks.single.title, 'Sell cabbage now');
      expect(tasks.single.detail, 'Rs 9,250 per 100 kg. No better day this week.');
      expect(tasks.single.action, TodayAction.seePrices);
    });

    test('wait with days', () {
      final tasks =
          buildTodayTasks(field: field(online: true), forecast: forecast(sell: SellAdvice.wait, daysAhead: 3));
      expect(tasks.single.title, 'Wait 3 days to sell cabbage');
      expect(tasks.single.tone, Tone.info);
    });

    test('wait one day is singular', () {
      final tasks =
          buildTodayTasks(field: field(online: true), forecast: forecast(sell: SellAdvice.wait, daysAhead: 1));
      expect(tasks.single.title, 'Wait 1 day to sell cabbage');
    });

    test('withheld advice adds no row', () {
      expect(buildTodayTasks(field: field(online: true), forecast: forecast(sell: SellAdvice.withheld)), isEmpty);
    });
  });

  group('sensor row', () {
    test('offline sensor offers help', () {
      final tasks = buildTodayTasks(field: field(online: false));
      expect(tasks.single.title, 'Sensor offline');
      expect(tasks.single.action, TodayAction.sensorHelp);
    });

    test('no sensor is neutral, no action', () {
      final tasks = buildTodayTasks(field: field(deviceId: null));
      expect(tasks.single.title, 'No sensor on this field');
      expect(tasks.single.tone, Tone.neutral);
      expect(tasks.single.action, isNull);
    });

    test('online sensor adds nothing', () => expect(buildTodayTasks(field: field(online: true)), isEmpty));
  });

  test('order: irrigation, selling, sensor', () {
    final tasks = buildTodayTasks(field: field(online: false), advice: advice(), forecast: forecast());
    expect(tasks.map((t) => t.action), [TodayAction.startIrrigation, TodayAction.seePrices, TodayAction.sensorHelp]);
  });

  group('rainFootnote', () {
    test('none', () => expect(rainFootnote(0, 0), 'No rain expected'));
    test('today only', () => expect(rainFootnote(1.3, 0), 'All of it today'));
    test('tomorrow only', () => expect(rainFootnote(0, 2), 'All of it tomorrow'));
    test('both', () => expect(rainFootnote(1.3, 2), '1.3 today, 2 tomorrow'));
  });
}
