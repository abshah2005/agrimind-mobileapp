import 'package:agrimind/app/app.dart';
import 'package:agrimind/core/connectivity/connectivity_provider.dart';
import 'package:agrimind/core/prefs/local_prefs.dart';
import 'package:agrimind/core/error/result.dart';
import 'package:agrimind/core/firebase/firebase_bootstrap.dart';
import 'package:agrimind/core/platform/app_version.dart';
import 'package:agrimind/core/time/day_key.dart';
import 'package:agrimind/features/assistant/assistant.dart';
import 'package:agrimind/features/auth/auth.dart';
import 'package:agrimind/features/fertilizer/fertilizer.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/pump/pump.dart';
import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:agrimind/features/notifications/notifications.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:agrimind/features/quota/quota.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// A session controller with a fixed starting state and no backend.
class FakeSessionController extends SessionController {
  FakeSessionController(this.initial);
  final SessionState initial;

  @override
  Future<SessionState> build() async => initial;

  @override
  Future<void> signOut() async => state = const AsyncData(Unauthenticated());

  final List<Map<String, Object?>> profileUpdates = [];

  @override
  Future<Result<AppUser>> updateProfile(Map<String, Object?> changes) async {
    profileUpdates.add(changes);
    final u = (state.value! as Authenticated).user;
    final next = AppUser(
      username: u.username,
      name: u.name,
      role: u.role,
      mustChangePassword: u.mustChangePassword,
      farmerAddress: u.farmerAddress,
      language: changes.containsKey('preferred_language')
          ? AppLanguage.parse(changes['preferred_language'] as String?)
          : u.language,
      quietHoursStart:
          changes.containsKey('quiet_hours_start') ? changes['quiet_hours_start'] as int? : u.quietHoursStart,
      quietHoursEnd: changes.containsKey('quiet_hours_end') ? changes['quiet_hours_end'] as int? : u.quietHoursEnd,
    );
    state = AsyncData(Authenticated(next));
    return Success(next);
  }
}

const demoFarmer = AppUser(
  username: 'ali.raza',
  name: 'Ali Raza',
  role: UserRole.farmer,
  mustChangePassword: false,
  farmerAddress: '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
);

/// Pumps the real app with fakes for everything that would reach a device API or the network.
Future<void> pumpApp(
  WidgetTester tester, {
  required SessionState session,
  bool online = true,
  FieldsRepository? fieldsRepository,
  QuotaRepository? quotaRepository,
  IrrigationRepository? irrigationRepository,
  PumpRepository? pumpRepository,
  PricesRepository? pricesRepository,
  AssistantRepository? assistantRepository,
  NotificationsRepository? notificationsRepository,
  FakeSessionController? sessionController,
  FakePushMessaging? pushMessaging,
  FakePushDevicesRepository? pushDevices,
  DateTime? now,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(() => sessionController ?? FakeSessionController(session)),
        connectivityStatusProvider.overrideWith((ref) => Stream.value(online)),
        fieldsRepositoryProvider.overrideWithValue(fieldsRepository ?? FakeFieldsRepository()),
        irrigationRepositoryProvider.overrideWithValue(irrigationRepository ?? FakeIrrigationRepository()),
        pricesRepositoryProvider.overrideWithValue(pricesRepository ?? FakePricesRepository()),
        quotaRepositoryProvider.overrideWithValue(quotaRepository ?? FakeQuotaRepository()),
        if (now != null) clockProvider.overrideWithValue(() => now),
        pumpRepositoryProvider.overrideWithValue(pumpRepository ?? FakePumpRepository()),
        fertilizerRepositoryProvider.overrideWithValue(FakeFertilizerRepository()),
        assistantRepositoryProvider.overrideWithValue(assistantRepository ?? FakeAssistantRepository()),
        notificationsRepositoryProvider.overrideWithValue(notificationsRepository ?? FakeNotificationsRepository()),
        pushDevicesRepositoryProvider.overrideWithValue(pushDevices ?? FakePushDevicesRepository()),
        if (pushMessaging != null) ...[
          firebaseBootstrapProvider.overrideWithValue(const FirebaseBootstrap(pushReady: true)),
          pushMessagingProvider.overrideWithValue(pushMessaging),
          appVersionProvider.overrideWithValue(const AppVersion('0.2.0', '17')),
        ],
        ...overrides,
      ],
      retry: (_, __) => null,
      child: const AgriMindApp(),
    ),
  );
  await tester.pumpAndSettle();
}
