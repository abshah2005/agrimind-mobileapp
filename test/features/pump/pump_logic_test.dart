import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/ui/tone.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/pump/application/pump_history.dart';
import 'package:agrimind/features/pump/application/pump_providers.dart';
import 'package:agrimind/features/pump/data/dto/pump_dto.dart';
import 'package:agrimind/features/pump/data/mappers/pump_mapper.dart';
import 'package:agrimind/features/pump/pump.dart';
import 'package:flutter_test/flutter_test.dart';

PumpDecision decision(DecisionAction a) => PumpDecision(
      action: a,
      reason: 'Because.',
      litres: 133835,
      waterMm: 13.2,
      soilMoisture: 23,
      time: DateTime.utc(2026, 12, 11, 11, 27),
    );

void main() {
  group('describeStart', () {
    test('started', () {
      final o = describeStart(PumpActionResult(acted: true, decision: decision(DecisionAction.start)));
      expect(o.started, isTrue);
      expect(o.tone, Tone.success);
      expect(o.message, '133,835 L planned for 13.2 mm.');
    });

    test('the backend decided no watering is needed', () {
      final o = describeStart(PumpActionResult(acted: false, decision: decision(DecisionAction.skip)));
      expect(o.started, isFalse);
      expect(o.title, 'No watering needed now');
      expect(o.message, 'Because.');
    });

    test('quota used up', () {
      final o = describeStart(PumpActionResult(acted: false, decision: decision(DecisionAction.blockedQuota)));
      expect(o.title, 'Not started: water quota used up');
      expect(o.tone, Tone.danger);
    });

    test('quota unverified points to the agriculture office', () {
      final o = describeStart(
        PumpActionResult(acted: false, decision: decision(DecisionAction.blockedQuotaUnverified)),
      );
      expect(o.title, 'Not started: quota could not be checked');
      expect(o.message, contains('agriculture office'));
    });
  });

  group('describeFailure', () {
    test('WORKER_UNAVAILABLE is calm and shows the Roman Urdu message', () {
      final o = describeFailure(
        'The pump did not start',
        const ServerException('Worker down.', 503, 'WORKER_UNAVAILABLE', 'Background service band hai.'),
      );
      expect(o.title, 'Pump abhi start nahi ho sakta');
      expect(o.message, 'Background service band hai.');
      expect(o.tone, Tone.warning);
    });

    test('other failures keep the backend message', () {
      final o = describeFailure('The pump did not start', const ServerException('Boom', 500));
      expect(o.tone, Tone.danger);
      expect(o.message, 'Boom');
    });
  });

  group('describeStop', () {
    test('simulated pump: litres and ledger state', () {
      final o = describeStop(
          const PumpStopResult(waitingForDevice: false, litres: 45000, ledgerStatus: LedgerStatus.pending));
      expect(o.title, 'Pump stopped');
      expect(o.message, '45,000 L used. It will be recorded on the quota ledger when it is reachable.');
    });

    test('device: waiting for its confirmation', () {
      final o = describeStop(const PumpStopResult(waitingForDevice: true));
      expect(o.title, 'Stopping the pump');
    });
  });

  group('describeEvent', () {
    final run = EventRun(
      status: 'completed',
      trigger: RunTrigger.auto,
      simulated: false,
      startedAt: DateTime.utc(2026, 12, 10, 4, 30),
      endedAt: DateTime.utc(2026, 12, 10, 8, 59),
      ledgerStatus: LedgerStatus.recorded,
    );

    test('mode change names the person', () {
      final r = describeEvent(FieldEvent(
        id: 1,
        time: DateTime.utc(2026, 12, 11, 11, 16),
        kind: 'mode',
        detail: 'Pump mode set to manual',
        actor: 'ali.raza',
      ));
      expect(r.title, 'Switched to manual');
      expect(r.subtitle, '11 Dec, 16:16 · ali.raza');
    });

    test('automatic start does not name "system"', () {
      final r = describeEvent(FieldEvent(
        id: 2,
        time: DateTime.utc(2026, 12, 10, 4, 30),
        kind: 'start',
        detail: '',
        actor: 'system',
        litres: 403950,
        run: run,
      ));
      expect(r.title, 'Started by the model');
      expect(r.subtitle, '10 Dec, 09:30');
      expect(r.litres, '403,950 L planned');
    });

    test('a finished run shows its duration, litres and ledger state', () {
      final r = describeEvent(FieldEvent(
        id: 3,
        time: DateTime.utc(2026, 12, 10, 8, 59),
        kind: 'stop',
        detail: '',
        litres: 403950,
        run: run,
      ));
      expect(r.title, 'Pump stopped');
      expect(r.subtitle, '10 Dec, 13:59 · after 4 h 29 min');
      expect(r.ledgerLabel, 'On chain');
    });

    test('unknown kinds fall back to the backend sentence', () {
      final r = describeEvent(FieldEvent(id: 4, time: DateTime.utc(2026, 12, 10), kind: 'new', detail: 'Something'));
      expect(r.title, 'Something');
    });
  });

  group('PumpStatus', () {
    PumpStatus running({double elapsed = 30}) => PumpStatus(
          fieldId: 1,
          mode: PumpMode.manual,
          running: true,
          litresPerMinute: 1500,
          plannedLitres: 90000,
          deviceOnline: true,
          hasDevice: true,
          stopRequested: false,
          ledgerPending: 0,
          elapsedMinutes: elapsed,
        );

    test('progress from elapsed time and pump rate', () => expect(running().progress, 0.5));
    test('progress never passes 1', () => expect(running(elapsed: 500).progress, 1));
    test('planned minutes', () => expect(running().plannedMinutes, 60));
  });

  test('status DTO parses a running pump with its last decision', () {
    final s = PumpStatusDto.fromJson({
      'field_id': 1,
      'farmer': '0xabc',
      'area_acre': 2.5,
      'mode': 'auto',
      'running': true,
      'run_id': 9,
      'run_status': 'running',
      'started_at': '2026-12-11T04:30:00Z',
      'elapsed_min': 12.5,
      'planned_litres': 133835,
      'pump_l_per_min': 1500,
      'device': false,
      'device_id': 'esp32-01',
      'device_online': false,
      'stop_requested': false,
      'trigger': 'auto',
      'ledger_pending': 1,
      'last_decision': {
        'action': 'START',
        'reason': 'Dry',
        'litres': 133835,
        'water_mm': 13.2,
        'soil_moisture': 23,
        'time': '2026-12-11T04:29:00Z',
        'field_id': 1,
        'field_name': 'A',
        'crop': 'Cabbage',
        'crop_day': 52,
        'area_acre': 2.5,
        'method': 'rule',
        'model_reason': '',
      },
    }).toModel();
    expect(s.mode, PumpMode.auto);
    expect(s.trigger, RunTrigger.auto);
    expect(s.hasDevice, isTrue);
    expect(s.lastDecision!.action, DecisionAction.start);
    expect(s.ledgerPending, 1);
  });
}
