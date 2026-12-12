import '../../../../core/time/day_key.dart';
import '../../models/field.dart';
import '../../models/field_event.dart';
import '../../models/sensor_reading.dart';
import '../dto/field_dto.dart';

extension FieldDtoMapper on FieldDto {
  Field toModel() => Field(
        id: id,
        name: name,
        crop: crop,
        cropName: cropName,
        cropDay: cropDay,
        areaAcre: areaAcre,
        sownOn: DayKey.parse(sownOn),
        pumpMode: PumpMode.parse(pumpMode),
        pumpRunning: pumpRunning,
        deviceOnline: deviceOnline,
        deviceId: deviceId,
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      );
}

extension DeviceStatusDtoMapper on DeviceStatusDto {
  DeviceStatus toModel() =>
      DeviceStatus(deviceId: deviceId, online: online, lastSeenSecondsAgo: lastSeenSecAgo, label: label);
}

extension SensorDataDtoMapper on SensorDataDto {
  SensorReading toModel() => SensorReading(
        fieldId: fieldId,
        soilMoisture: soilMoisture,
        temperature: temperature,
        humidity: humidity,
        simulated: simulated,
        timestamp: timestamp,
      );
}

extension SensorHistoryDtoMapper on SensorHistoryDto {
  SensorHistory toModel() => SensorHistory(
        hours: hours,
        simulated: simulated,
        points: [
          for (final p in points) SensorPoint(time: p.time, moisture: p.moisture, simulated: p.source != 'esp32'),
        ],
      );
}

extension FieldEventDtoMapper on FieldEventDto {
  FieldEvent toModel() {
    final r = run;
    return FieldEvent(
      id: id,
      time: ts,
      kind: kind,
      detail: detail,
      actor: actor,
      litres: litres,
      txHash: txHash,
      run: r == null
          ? null
          : EventRun(
              status: r.status,
              trigger: RunTrigger.parse(r.trigger),
              simulated: r.target == 'simulated',
              startedAt: r.startedAt,
              endedAt: r.endedAt,
              ledgerStatus: LedgerStatus.parse(r.ledgerStatus),
            ),
    );
  }
}
