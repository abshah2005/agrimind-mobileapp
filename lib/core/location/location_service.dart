import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

import 'package:geolocator/geolocator.dart' as geo;
import 'package:geolocator/geolocator.dart' show Geolocator, LocationAccuracy, LocationPermission, LocationSettings;

import '../error/app_exception.dart';
import '../error/request_guard.dart';
import '../error/result.dart';

/// The phone's position, for "Use my location" on My field. Permission is asked here, at
/// first use, never on launch. Every failure becomes an [AppException] the screen can show.
class LocationService {
  const LocationService();

  Future<Result<({double latitude, double longitude})>> current() => guardRequest(() async {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw const PermissionDeniedException(
            'Location is turned off on this phone. Turn it on in the quick settings and try again.',
            permissionLabel: 'Location',
          );
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.deniedForever) {
          throw const PermissionDeniedException(
            'AgriMind is not allowed to use your location. You can allow it in the phone settings.',
            permissionLabel: 'Location',
            isPermanent: true,
          );
        }
        if (permission == LocationPermission.denied) {
          throw const PermissionDeniedException(
            'Without location access, type the latitude and longitude instead.',
            permissionLabel: 'Location',
          );
        }
        try {
          final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
          );
          return (latitude: p.latitude, longitude: p.longitude);
        } on TimeoutException {
          throw const UnknownException('The phone could not find its position. Step outside and try again.');
        } on geo.PermissionDeniedException {
          throw const PermissionDeniedException(
            'AgriMind is not allowed to use your location.',
            permissionLabel: 'Location',
          );
        } on geo.LocationServiceDisabledException {
          throw const PermissionDeniedException(
            'Location is turned off on this phone. Turn it on and try again.',
            permissionLabel: 'Location',
          );
        }
      });

  /// Opens this app's page in the phone settings (after a permanent denial).
  Future<void> openSettings() => Geolocator.openAppSettings();
}

final locationServiceProvider = Provider<LocationService>((ref) => const LocationService());
