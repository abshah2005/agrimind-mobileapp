import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// "0.2.0+17": the pubspec version and the CI build number. Sent with push registration and,
/// as `X-App-Version`, on every request (backend ADR-0024).
@immutable
class AppVersion {
  const AppVersion(this.name, this.build);

  final String name;
  final String build;

  @override
  String toString() => build.isEmpty ? name : '$name+$build';

  static Future<AppVersion> read() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return AppVersion(info.version, info.buildNumber);
    } catch (_) {
      return const AppVersion('0.0.0', '');
    }
  }
}

/// Read once in `main()` and injected with an override.
final appVersionProvider = Provider<AppVersion>((ref) => const AppVersion('0.0.0', ''));
