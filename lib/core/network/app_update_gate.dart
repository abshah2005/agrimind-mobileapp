import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/app_exception.dart';

/// Set once the backend answers `426 APP_UPDATE_REQUIRED`; the app then shows only the update
/// screen. Cleared only by installing a newer build (a fresh start).
class AppUpdateGate extends Notifier<UpdateRequiredException?> {
  @override
  UpdateRequiredException? build() => null;

  void require(UpdateRequiredException e) => state ??= e;
}

final appUpdateGateProvider = NotifierProvider<AppUpdateGate, UpdateRequiredException?>(AppUpdateGate.new);
