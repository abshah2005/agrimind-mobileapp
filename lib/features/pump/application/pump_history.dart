import 'package:flutter/foundation.dart';

import '../../../core/format/fmt.dart';
import '../../../core/time/day_key.dart';
import '../../../core/ui/tone.dart';
import '../../fields/fields.dart';

/// One row of "Pump history" in the farmer's words (mirrors the web dashboard's wording).
@immutable
class HistoryRow {
  const HistoryRow({
    required this.tone,
    required this.title,
    required this.subtitle,
    this.litres,
    this.ledgerLabel,
    this.ledgerTone,
  });

  final Tone tone;
  final String title;
  final String subtitle;
  final String? litres;
  final String? ledgerLabel;
  final Tone? ledgerTone;
}

HistoryRow describeEvent(FieldEvent e) {
  final when = PkTime.dayTime(e.time);
  final by = e.byPerson ? ' · ${e.actor}' : '';
  final run = e.run;

  switch (e.kind) {
    case 'mode':
      final auto = e.detail.toLowerCase().endsWith('auto');
      return HistoryRow(
          tone: Tone.neutral, title: 'Switched to ${auto ? 'automatic' : 'manual'}', subtitle: '$when$by');
    case 'start' when run != null:
      final title = switch (run.trigger) {
        RunTrigger.auto => 'Started by the model',
        RunTrigger.override => 'Started without a quota check',
        RunTrigger.manual => 'Started by hand',
      };
      return HistoryRow(
        tone: run.trigger == RunTrigger.override ? Tone.warning : Tone.success,
        title: title,
        subtitle: '$when${run.trigger == RunTrigger.auto ? '' : by}${run.simulated ? ' · simulated pump' : ''}',
        litres: e.litres == null ? null : '${Fmt.grouped(e.litres!)} L planned',
      );
    case 'stop' when run != null:
      if (e.litres == null) {
        return HistoryRow(tone: Tone.neutral, title: 'Stop sent to the sensor box', subtitle: '$when$by');
      }
      if (run.cancelled) return HistoryRow(tone: Tone.neutral, title: 'Run cancelled', subtitle: '$when · ${e.detail}');
      final duration = run.duration;
      final (label, tone) = switch (run.ledgerStatus) {
        LedgerStatus.recorded => ('On chain', Tone.success),
        LedgerStatus.pending => ('Pending', Tone.warning),
        LedgerStatus.failed => ('Failed', Tone.danger),
        LedgerStatus.none => ('Not recorded', Tone.neutral),
      };
      return HistoryRow(
        tone: Tone.neutral,
        title: 'Pump stopped',
        subtitle: '$when${duration == null ? '' : ' · after ${Fmt.duration(duration)}'}',
        litres: '${Fmt.grouped(e.litres!)} L',
        ledgerLabel: label,
        ledgerTone: tone,
      );
    case 'ledger' when e.txHash != null && run != null:
      return HistoryRow(
        tone: Tone.info,
        title: 'Recorded ${DayKey.ofInstant(run.endedAt ?? run.startedAt).shortLabel} run',
        subtitle: when,
        litres: e.litres == null ? null : '${Fmt.grouped(e.litres!)} L',
        ledgerLabel: 'On chain',
        ledgerTone: Tone.success,
      );
    case 'ledger':
      return HistoryRow(tone: Tone.danger, title: 'Ledger record failed', subtitle: '$when · ${e.detail}');
    case 'blocked':
      return HistoryRow(tone: Tone.danger, title: 'Start blocked', subtitle: '$when · ${e.detail}');
    case 'override':
      return HistoryRow(tone: Tone.warning, title: 'Quota check overridden', subtitle: '$when$by');
    default:
      return HistoryRow(tone: Tone.neutral, title: e.detail, subtitle: '$when$by');
  }
}
