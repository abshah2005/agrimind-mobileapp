/// Every environment value, URL, timeout and tunable default lives here.
///
/// Environment values are compile-time constants from `--dart-define-from-file=env/<env>.json`
/// (see env/README.md). Nothing else in the app reads `String.fromEnvironment` or hardcodes a URL.
library;

enum AppEnvironment {
  local,
  prod;

  static AppEnvironment parse(String raw) => switch (raw) {
        'prod' => AppEnvironment.prod,
        _ => AppEnvironment.local,
      };
}

abstract final class AppConfig {
  static const String _rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'local');
  static const String _rawApiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');

  static const bool _serverMaySleep = bool.fromEnvironment('SERVER_MAY_SLEEP');

  static AppEnvironment get environment => AppEnvironment.parse(_rawEnv);
  static bool get isProd => environment == AppEnvironment.prod;

  /// Backend root without a trailing slash. The API has no version prefix (backend decision).
  static String get apiBaseUrl =>
      _rawApiBaseUrl.endsWith('/') ? _rawApiBaseUrl.substring(0, _rawApiBaseUrl.length - 1) : _rawApiBaseUrl;

  /// Throws when the compiled configuration is unsafe. Called once from `main()` so a bad
  /// build fails on launch instead of leaking traffic over plain HTTP.
  static void validate() {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('API_BASE_URL "$apiBaseUrl" is not a valid URL.');
    }
    if (isProd && uri.scheme != 'https') {
      throw StateError('A prod build needs an https API_BASE_URL, got "$apiBaseUrl".');
    }
  }

  /// The backend runs on a plan that sleeps when idle (Render free: after 15 minutes without
  /// requests). The first request after a nap waits while the server starts, up to about a
  /// minute, so timeouts are longer and sign-in explains the wait. `SERVER_MAY_SLEEP` in the env file.
  static bool get serverMaySleep => _serverMaySleep;

  // Networking
  static Duration get connectTimeout => Duration(seconds: serverMaySleep ? 30 : 10);
  static Duration get receiveTimeout => Duration(seconds: serverMaySleep ? 75 : 20);
  static Duration get sendTimeout => const Duration(seconds: 20);

  /// How long sign-in waits before saying the server is waking up.
  static const Duration wakeUpHintAfter = Duration(seconds: 6);

  /// Live farm data (sensor, pump) is refetched this often while a screen shows it.
  /// The backend logs sensors every 30 s, so polling faster shows nothing new.
  static const Duration livePollInterval = Duration(seconds: 30);

  /// Soil moisture (% VWC) below which the crop is stressed and irrigation is due. Mirrors the
  /// backend (domain/irrigation.py RULE_DRY_PCT, alert_service.py LOW_MOISTURE_PCT).
  static const double irrigationTriggerPct = 25;

  /// Pakistan Standard Time. Pakistan has no daylight saving, so a fixed offset is exact.
  /// The API sends UTC; the UI always shows Pakistan time (backend API convention).
  static const Duration pakistanUtcOffset = Duration(hours: 5);
}
