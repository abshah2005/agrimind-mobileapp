import 'package:flutter/foundation.dart';

/// One signed-in device of the user (backend `auth_sessions`).
@immutable
class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.isMobile,
    required this.isCurrent,
    required this.createdAt,
    required this.lastUsedAt,
    this.deviceName,
    this.userAgent,
    this.receivesPush = false,
  });

  final String id;
  final bool isMobile;

  /// This phone.
  final bool isCurrent;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final String? deviceName;
  final String? userAgent;
  final bool receivesPush;

  /// "Samsung SM-A145F", "Web browser".
  String get label => deviceName ?? (isMobile ? 'Phone' : 'Web browser');
}
