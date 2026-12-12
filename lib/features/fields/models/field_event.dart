import 'package:flutter/foundation.dart';

enum RunTrigger {
  manual,
  auto,
  override;

  static RunTrigger parse(String? raw) => switch (raw) {
        'auto' => RunTrigger.auto,
        'override' => RunTrigger.override,
        _ => RunTrigger.manual,
      };
}

/// Ledger state of a finished pump run's litres.
enum LedgerStatus {
  recorded,
  pending,
  failed,
  none;

  static LedgerStatus parse(String? raw) => switch (raw) {
        'recorded' => LedgerStatus.recorded,
        'pending' || 'sending' => LedgerStatus.pending,
        'failed' => LedgerStatus.failed,
        _ => LedgerStatus.none,
      };
}

/// Current state of the pump run an event belongs to.
@immutable
class EventRun {
  const EventRun({
    required this.status,
    required this.trigger,
    required this.simulated,
    required this.startedAt,
    required this.ledgerStatus,
    this.endedAt,
  });

  /// starting, running, stopping, completed, cancelled.
  final String status;
  final RunTrigger trigger;
  final bool simulated;
  final DateTime startedAt;
  final DateTime? endedAt;
  final LedgerStatus ledgerStatus;

  bool get cancelled => status == 'cancelled';
  Duration? get duration => endedAt?.difference(startedAt);
}

/// Something that happened on a field: pump start/stop, mode change, a quota block, a ledger
/// record. Newest first from the API.
@immutable
class FieldEvent {
  const FieldEvent({
    required this.id,
    required this.time,
    required this.kind,
    required this.detail,
    this.actor,
    this.litres,
    this.txHash,
    this.run,
  });

  final int id;
  final DateTime time;

  /// start, stop, mode, blocked, override, ledger, field.
  final String kind;

  /// Backend sentence; shown when there is no friendlier wording.
  final String detail;

  /// Username, or "system" for automation.
  final String? actor;
  final int? litres;
  final String? txHash;
  final EventRun? run;

  bool get byPerson => actor != null && actor != 'system';
}
