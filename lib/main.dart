import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/notifications/local_notifications.dart';
import 'core/platform/app_version.dart';
import 'core/prefs/local_prefs.dart';

/// Push that arrives while the app is in the background or closed. The backend sends a
/// notification message, which Android shows by itself in the right channel; tapping it is
/// handled on the next launch (`getInitialMessage`) or resume (`onMessageOpenedApp`). So there
/// is nothing to do here, but FCM needs a top-level handler registered.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validate();

  // Geist is bundled under assets/fonts: never download fonts on a farmer's data plan.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Geist'], license);
  });

  final prefs = await SharedPreferences.getInstance();
  final version = await AppVersion.read();
  final firebase = await bootstrapFirebase();
  if (firebase.pushReady) {
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
    await createNotificationChannels();
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appVersionProvider.overrideWithValue(version),
        firebaseBootstrapProvider.overrideWithValue(firebase),
      ],
      // Riverpod 3 retries failed providers by default. Disabled: screens show an explicit
      // "Try again" instead of hammering a backend that is down.
      retry: (retryCount, error) => null,
      child: const AgriMindApp(),
    ),
  );
}
