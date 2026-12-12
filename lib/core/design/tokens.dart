import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_metrics.dart';
import 'app_motion.dart';
import 'app_typography.dart';

/// The only way widgets reach design values. No widget constructs a Color, padding number,
/// radius or Duration itself.
extension AppTokens on BuildContext {
  T _ext<T extends ThemeExtension<T>>() {
    final value = Theme.of(this).extension<T>();
    assert(value != null, '$T missing from the theme: build ThemeData with AppTheme.');
    return value!;
  }

  AppColors get colors => _ext<AppColors>();
  AppSpacing get space => _ext<AppSpacing>();
  AppShape get shape => _ext<AppShape>();
  AppElevation get elevation => _ext<AppElevation>();
  AppTypography get type => _ext<AppTypography>();

  bool get prefersReducedMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
  AppMotion get motion => prefersReducedMotion ? AppMotion.reduced : AppMotion.standardSet;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
