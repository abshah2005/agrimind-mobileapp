import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../design/tokens.dart';

/// A small "LOCAL" corner tag in non-prod builds, so a test APK is never mistaken for the
/// real one on a farmer's phone.
class EnvRibbon extends StatelessWidget {
  const EnvRibbon({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppConfig.isProd) return child;
    return Banner(
      message: AppConfig.environment.name.toUpperCase(),
      location: BannerLocation.topEnd,
      color: context.colors.info.solid,
      textStyle: context.type.badge.copyWith(color: context.colors.onDanger),
      child: child,
    );
  }
}
