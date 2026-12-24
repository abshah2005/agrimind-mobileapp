import 'package:flutter/foundation.dart';

import '../../fields/fields.dart';

enum DecisionAction {
  start,
  skip,

  /// The season's water quota is used up.
  blockedQuota,

  /// The quota ledger could not be read, so the pump stays off (fails closed).
  blockedQuotaUnverified;

  static DecisionAction parse(String raw) => switch (raw) {
        'START' => DecisionAction.start,
        'BLOCKED_QUOTA' => DecisionAction.blockedQuota,
        'BLOCKED_QUOTA_UNVERIFIED' => DecisionAction.blockedQuotaUnverified,
        _ => DecisionAction.skip,
      };

  bool get isBlocked => this == blockedQuota || this == blockedQuotaUnverified;
}

/// What the backend decided at its last check (model + safety guards + quota).
@immutable
class PumpDecision {
  const PumpDecision({
    required this.action,
    required this.reason,
    required this.litres,
    required this.waterMm,
    required this.soilMoisture,
    required this.time,
    this.runMinutes,
  });

  final DecisionAction action;
  final String reason;
  final int litres;
  final double waterMm;
  final double soilMoisture;
  final DateTime time;
  final double? runMinutes;
}

/// A field's pump: mode, the active run if any, and records still waiting for the ledger.
@immutable
class PumpStatus {
  const PumpStatus({
    required this.fieldId,
    required this.mode,
    required this.running,
    required this.litresPerMinute,
    required this.plannedLitres,
    required this.deviceOnline,
    required this.hasDevice,
    required this.stopRequested,
    required this.ledgerPending,
    this.runStatus,
    this.startedAt,
    this.elapsedMinutes,
    this.trigger,
    this.lastDecision,
  });

  final int fieldId;
  final PumpMode mode;
  final bool running;
  final double litresPerMinute;

  /// Litres the active run was started for.
  final int plannedLitres;
  final bool deviceOnline;
  final bool hasDevice;
  final bool stopRequested;

  /// Finished runs whose litres are not on the ledger yet.
  final int ledgerPending;

  /// starting, running, stopping.
  final String? runStatus;
  final DateTime? startedAt;
  final double? elapsedMinutes;
  final RunTrigger? trigger;
  final PumpDecision? lastDecision;

  /// Estimated share of the planned water already delivered (0..1).
  double get progress {
    final minutes = elapsedMinutes;
    if (!running || minutes == null || plannedLitres <= 0) return 0;
    return (minutes * litresPerMinute / plannedLitres).clamp(0, 1).toDouble();
  }

  /// Minutes the whole planned run takes at the pump's rate.
  double? get plannedMinutes => litresPerMinute <= 0 ? null : plannedLitres / litresPerMinute;

  bool get stopping => runStatus == 'stopping' || stopRequested;
}

/// Outcome of asking the backend to start or check: it may decide not to start.
@immutable
class PumpActionResult {
  const PumpActionResult({required this.acted, this.decision, this.note});

  /// A pump run was started.
  final bool acted;
  final PumpDecision? decision;
  final String? note;
}

@immutable
class PumpStopResult {
  const PumpStopResult({required this.waitingForDevice, this.litres, this.ledgerStatus, this.note});

  /// Stop sent to the ESP32; litres follow when it confirms.
  final bool waitingForDevice;
  final int? litres;
  final LedgerStatus? ledgerStatus;
  final String? note;
}

/// The backend's background worker (ADR-0020). While it is stopped, pumps cannot start,
/// automatic irrigation is paused and simulated readings stop changing. Stopping always works.
@immutable
class WorkerStatus {
  const WorkerStatus({required this.running, this.lastSeenAt});

  final bool running;
  final DateTime? lastSeenAt;
}
