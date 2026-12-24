import 'package:flutter/foundation.dart';

import '../../../core/time/day_key.dart';

enum PumpMode {
  manual,
  auto;

  static PumpMode parse(String raw) => raw == 'auto' ? PumpMode.auto : PumpMode.manual;
}

/// A farmer's plot with its own crop, pump and (optionally) an ESP32 sensor node.
@immutable
class Field {
  const Field({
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
    this.deviceId,
    this.locationName,
    this.ownerUsername,
    this.ownerName,
    this.latitude,
    this.longitude,
  });

  final int id;
  final String name;

  /// Catalogue key, also the price API's crop id ("Cabbage", "GreenChilli").
  final String crop;

  /// Display name ("Green chilli").
  final String cropName;

  /// Days since sowing, Pakistan time.
  final int cropDay;
  final double areaAcre;
  final DayKey sownOn;
  final PumpMode pumpMode;
  final bool pumpRunning;
  final String? deviceId;
  final bool deviceOnline;
  final String? locationName;

  /// The farmer account that owns the field. Fields belong to accounts, not wallets: a farmer
  /// moved to a new wallet keeps them (backend ADR-0023).
  final String? ownerUsername;
  final String? ownerName;

  /// Field location; null = not set (the default region's weather is used).
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;

  bool get hasDevice => deviceId != null;

  /// Readings are simulated when there is no sensor or it is not reporting.
  bool get readingsSimulated => !hasDevice || !deviceOnline;

  /// "Cabbage · 2.5 acres · sensor offline" (switcher subtitle).
  String get summary {
    final area = areaAcre == areaAcre.roundToDouble() ? areaAcre.toStringAsFixed(0) : areaAcre.toString();
    final acres = '$area ${areaAcre == 1 ? 'acre' : 'acres'}';
    final sensor = !hasDevice ? 'no sensor' : (deviceOnline ? 'sensor online' : 'sensor offline');
    return '$cropName · $acres · $sensor';
  }

  @override
  bool operator ==(Object other) =>
      other is Field &&
      other.id == id &&
      other.name == name &&
      other.crop == crop &&
      other.cropDay == cropDay &&
      other.areaAcre == areaAcre &&
      other.pumpMode == pumpMode &&
      other.pumpRunning == pumpRunning &&
      other.deviceId == deviceId &&
      other.deviceOnline == deviceOnline &&
      other.locationName == locationName &&
      other.ownerUsername == ownerUsername &&
      other.sownOn == sownOn &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(id, name, crop, cropDay, areaAcre, pumpMode, pumpRunning, deviceId, deviceOnline,
      locationName, ownerUsername, sownOn, latitude, longitude);
}

/// A field's sensor node as the backend sees it.
@immutable
class DeviceStatus {
  const DeviceStatus({required this.deviceId, required this.online, this.lastSeenSecondsAgo, this.label});

  final String deviceId;
  final bool online;
  final double? lastSeenSecondsAgo;
  final String? label;
}

/// One field with its sensor's live status (GET /fields/{id}).
@immutable
class FieldDetail {
  const FieldDetail({required this.field, this.device});

  final Field field;
  final DeviceStatus? device;
}
