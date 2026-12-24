import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Starts a sleeping backend (Render free plan) as early as possible: a `GET /health` that
/// nobody waits for, sent when the sign-in screen opens, so the server is up by the time the
/// farmer has typed their password. Does nothing for a backend that never sleeps.
void wakeServer(Dio dio) {
  if (!AppConfig.serverMaySleep) return;
  dio.get<Object?>('/health').ignore();
}
