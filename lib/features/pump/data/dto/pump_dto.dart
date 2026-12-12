import '../../../../core/network/json.dart';

/// Wire format of `PumpDecisionOut`.
class PumpDecisionDto {
  const PumpDecisionDto({
    required this.action,
    required this.reason,
    required this.litres,
    required this.waterMm,
    required this.soilMoisture,
    required this.time,
    this.runMinutes,
  });

  factory PumpDecisionDto.fromJson(Json json) => PumpDecisionDto(
        action: json.str('action'),
        reason: json.strOrNull('reason') ?? '',
        litres: json.intOrNull('litres') ?? 0,
        waterMm: json.dblOrNull('water_mm') ?? 0,
        soilMoisture: json.dblOrNull('soil_moisture') ?? 0,
        time: json.dateTime('time'),
        runMinutes: json.dblOrNull('run_minutes'),
      );

  final String action;
  final String reason;
  final int litres;
  final double waterMm;
  final double soilMoisture;
  final DateTime time;
  final double? runMinutes;
}

/// Wire format of `PumpStatusOut` (GET /fields/{id}/pump, POST .../mode).
class PumpStatusDto {
  const PumpStatusDto({
    required this.fieldId,
    required this.mode,
    required this.running,
    required this.litresPerMinute,
    required this.plannedLitres,
    required this.deviceOnline,
    required this.deviceId,
    required this.stopRequested,
    required this.ledgerPending,
    this.runStatus,
    this.startedAt,
    this.elapsedMinutes,
    this.trigger,
    this.lastDecision,
  });

  factory PumpStatusDto.fromJson(Json json) {
    final decision = json.objOrNull('last_decision');
    return PumpStatusDto(
      fieldId: json.integer('field_id'),
      mode: json.str('mode'),
      running: json.boolean('running'),
      litresPerMinute: json.dblOrNull('pump_l_per_min') ?? 0,
      plannedLitres: json.intOrNull('planned_litres') ?? 0,
      deviceOnline: json.boolOrNull('device_online') ?? false,
      deviceId: json.strOrNull('device_id'),
      stopRequested: json.boolOrNull('stop_requested') ?? false,
      ledgerPending: json.intOrNull('ledger_pending') ?? 0,
      runStatus: json.strOrNull('run_status'),
      startedAt: json.dateTimeOrNull('started_at'),
      elapsedMinutes: json.dblOrNull('elapsed_min'),
      trigger: json.strOrNull('trigger'),
      lastDecision: decision == null ? null : PumpDecisionDto.fromJson(decision),
    );
  }

  final int fieldId;
  final String mode;
  final bool running;
  final double litresPerMinute;
  final int plannedLitres;
  final bool deviceOnline;
  final String? deviceId;
  final bool stopRequested;
  final int ledgerPending;
  final String? runStatus;
  final DateTime? startedAt;
  final double? elapsedMinutes;
  final String? trigger;
  final PumpDecisionDto? lastDecision;
}

/// Wire format of `PumpActionOut` (POST .../start, .../evaluate).
class PumpActionDto {
  const PumpActionDto({required this.acted, this.decision, this.note});

  factory PumpActionDto.fromJson(Json json) {
    final decision = json.objOrNull('decision');
    return PumpActionDto(
      acted: json.boolean('acted'),
      decision: decision == null ? null : PumpDecisionDto.fromJson(decision),
      note: json.strOrNull('note'),
    );
  }

  final bool acted;
  final PumpDecisionDto? decision;
  final String? note;
}

/// Wire format of `PumpStopOut` (POST .../stop).
class PumpStopDto {
  const PumpStopDto({required this.stopping, this.litres, this.ledgerStatus, this.note, this.cancelled});

  factory PumpStopDto.fromJson(Json json) => PumpStopDto(
        stopping: json.boolOrNull('stopping') ?? false,
        litres: json.intOrNull('litres'),
        ledgerStatus: json.strOrNull('ledger_status'),
        note: json.strOrNull('note'),
        cancelled: json.strOrNull('cancelled'),
      );

  final bool stopping;
  final int? litres;
  final String? ledgerStatus;
  final String? note;
  final String? cancelled;
}
