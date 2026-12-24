import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Firebase could set up at launch. Firebase is used only for phone push (FCM); sign-in
/// and data are the AgriMind backend's. Without it (no Google Play services, tests) the app runs
/// normally and the inbox still works.
@immutable
class FirebaseBootstrap {
  const FirebaseBootstrap({required this.pushReady});

  final bool pushReady;
}

/// Called once in `main()`. The config comes from android/app/google-services.json through the
/// Google services Gradle plugin, so no options are passed here.
Future<FirebaseBootstrap> bootstrapFirebase() async {
  try {
    await Firebase.initializeApp();
    return const FirebaseBootstrap(pushReady: true);
  } catch (e) {
    debugPrint('Firebase unavailable, push is off: $e');
    return const FirebaseBootstrap(pushReady: false);
  }
}

/// Overridden in `main()` with the real result; off by default (tests).
final firebaseBootstrapProvider = Provider<FirebaseBootstrap>((ref) => const FirebaseBootstrap(pushReady: false));
