import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Samsung SM-A145F": sent at sign-in so the farmer's list of signed-in devices (and the
/// new-sign-in notice) names the phone. Null when it cannot be read; signing in never waits on it.
Future<String?> readDeviceName(DeviceInfoPlugin plugin) async {
  try {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    final info = await plugin.androidInfo;
    final brand = info.brand.isEmpty ? '' : '${info.brand[0].toUpperCase()}${info.brand.substring(1)}';
    final name = [brand, info.model].where((s) => s.trim().isNotEmpty).join(' ').trim();
    if (name.isEmpty) return null;
    return name.length > 80 ? name.substring(0, 80) : name;
  } catch (_) {
    return null;
  }
}

final deviceNameProvider = FutureProvider<String?>((ref) => readDeviceName(DeviceInfoPlugin()));
