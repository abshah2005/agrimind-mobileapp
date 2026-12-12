import '../../../fields/fields.dart';
import '../../models/pump_status.dart';
import '../dto/pump_dto.dart';

extension PumpDecisionDtoMapper on PumpDecisionDto {
  PumpDecision toModel() => PumpDecision(
        action: DecisionAction.parse(action),
        reason: reason,
        litres: litres,
        waterMm: waterMm,
        soilMoisture: soilMoisture,
        time: time,
        runMinutes: runMinutes,
      );
}

extension PumpStatusDtoMapper on PumpStatusDto {
  PumpStatus toModel() => PumpStatus(
        fieldId: fieldId,
        mode: PumpMode.parse(mode),
        running: running,
        litresPerMinute: litresPerMinute,
        plannedLitres: plannedLitres,
        deviceOnline: deviceOnline,
        hasDevice: deviceId != null,
        stopRequested: stopRequested,
        ledgerPending: ledgerPending,
        runStatus: runStatus,
        startedAt: startedAt,
        elapsedMinutes: elapsedMinutes,
        trigger: trigger == null ? null : RunTrigger.parse(trigger),
        lastDecision: lastDecision?.toModel(),
      );
}

extension PumpActionDtoMapper on PumpActionDto {
  PumpActionResult toModel() => PumpActionResult(acted: acted, decision: decision?.toModel(), note: note);
}

extension PumpStopDtoMapper on PumpStopDto {
  PumpStopResult toModel() => PumpStopResult(
        waitingForDevice: stopping,
        litres: litres,
        ledgerStatus: ledgerStatus == null ? null : LedgerStatus.parse(ledgerStatus),
        note: cancelled ?? note,
      );
}
