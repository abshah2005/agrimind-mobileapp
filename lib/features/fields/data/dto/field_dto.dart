import '../../../../core/network/json.dart';

/// Wire format of `FieldListItem` (GET /fields).
class FieldDto {
  const FieldDto({
    required this.id,
    required this.name,
    required this.crop,
    required this.cropName,
    required this.cropDay,
    required this.areaAcre,
    required this.sownOn,
    required this.pumpMode,
    required this.pumpRunning,
    required this.deviceOnline,
    required this.isActive,
    this.deviceId,
    this.locationName,
    this.ownerUsername,
    this.ownerName,
    this.latitude,
    this.longitude,
  });

  factory FieldDto.fromJson(Json json) => FieldDto(
        id: json.integer('id'),
        name: json.str('name'),
        crop: json.str('crop'),
        cropName: json.strOrNull('crop_name') ?? json.str('crop'),
        cropDay: json.intOrNull('crop_day') ?? 0,
        areaAcre: json.dbl('area_acre'),
        sownOn: json.str('sown_on'),
        pumpMode: json.strOrNull('pump_mode') ?? 'manual',
        pumpRunning: json.boolOrNull('pump_running') ?? false,
        deviceOnline: json.boolOrNull('device_online') ?? false,
        isActive: json.boolOrNull('is_active') ?? true,
        deviceId: json.strOrNull('device_id'),
        locationName: json.strOrNull('location_name'),
        ownerUsername: json.strOrNull('owner_username'),
        ownerName: json.strOrNull('owner_name'),
        latitude: json.dblOrNull('latitude'),
        longitude: json.dblOrNull('longitude'),
      );

  final int id;
  final String name;
  final String crop;
  final String cropName;
  final int cropDay;
  final double areaAcre;
  final String sownOn;
  final String pumpMode;
  final bool pumpRunning;
  final bool deviceOnline;
  final bool isActive;
  final String? deviceId;
  final String? locationName;

  /// The farmer account that owns the field (backend ADR-0023).
  final String? ownerUsername;
  final String? ownerName;
  final double? latitude;
  final double? longitude;
}

/// Wire format of `DeviceStatusOut` (inside FieldDetailOut).
class DeviceStatusDto {
  const DeviceStatusDto({required this.deviceId, required this.online, this.lastSeenSecAgo, this.label});

  factory DeviceStatusDto.fromJson(Json json) => DeviceStatusDto(
        deviceId: json.str('device_id'),
        online: json.boolOrNull('online') ?? false,
        lastSeenSecAgo: json.dblOrNull('last_seen_sec_ago'),
        label: json.strOrNull('label'),
      );

  final String deviceId;
  final bool online;
  final double? lastSeenSecAgo;
  final String? label;
}

/// Wire format of `SensorDataOut` (GET /fields/{id}/sensor-data).
class SensorDataDto {
  const SensorDataDto({
    required this.fieldId,
    required this.soilMoisture,
    required this.temperature,
    required this.humidity,
    required this.simulated,
    required this.timestamp,
  });

  factory SensorDataDto.fromJson(Json json) => SensorDataDto(
        fieldId: json.integer('field_id'),
        soilMoisture: json.dbl('soil_moisture'),
        temperature: json.dbl('temperature'),
        humidity: json.dbl('humidity'),
        simulated: json.boolOrNull('simulated') ?? json.strOrNull('source') != 'esp32',
        timestamp: json.dateTime('timestamp'),
      );

  final int fieldId;
  final double soilMoisture;
  final double temperature;
  final double humidity;
  final bool simulated;
  final DateTime timestamp;
}

/// Wire format of `SensorHistoryOut` (GET /fields/{id}/sensor-history).
class SensorHistoryDto {
  const SensorHistoryDto({required this.hours, required this.points, required this.simulated});

  factory SensorHistoryDto.fromJson(Json json) => SensorHistoryDto(
        hours: json.integer('hours'),
        simulated: json.boolOrNull('simulated') ?? false,
        points: [
          for (final p in json.objList('points'))
            (time: p.dateTime('ts'), moisture: p.dbl('moisture'), source: p.strOrNull('source') ?? 'simulator'),
        ],
      );

  final int hours;
  final List<({DateTime time, double moisture, String source})> points;
  final bool simulated;
}

/// Wire format of `EventOut` (GET /fields/{id}/events).
class FieldEventDto {
  const FieldEventDto({
    required this.id,
    required this.ts,
    required this.kind,
    required this.detail,
    this.actor,
    this.litres,
    this.txHash,
    this.run,
  });

  factory FieldEventDto.fromJson(Json json) {
    final run = json.objOrNull('run');
    return FieldEventDto(
      id: json.integer('id'),
      ts: json.dateTime('ts'),
      kind: json.str('kind'),
      detail: json.strOrNull('detail') ?? '',
      actor: json.strOrNull('actor'),
      litres: json.intOrNull('litres'),
      txHash: json.strOrNull('tx_hash'),
      run: run == null
          ? null
          : (
              status: run.str('status'),
              trigger: run.strOrNull('trigger'),
              target: run.strOrNull('target'),
              startedAt: run.dateTime('started_at'),
              endedAt: run.dateTimeOrNull('ended_at'),
              ledgerStatus: run.strOrNull('ledger_status'),
            ),
    );
  }

  final int id;
  final DateTime ts;
  final String kind;
  final String detail;
  final String? actor;
  final int? litres;
  final String? txHash;
  final ({
    String status,
    String? trigger,
    String? target,
    DateTime startedAt,
    DateTime? endedAt,
    String? ledgerStatus,
  })? run;
}
