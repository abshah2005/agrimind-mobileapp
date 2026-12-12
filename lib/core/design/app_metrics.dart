import 'package:flutter/material.dart';

/// Spacing scale from the design system (space-1 … space-12). Nothing off-scale.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.s1 = 4,
    this.s2 = 8,
    this.s3 = 12,
    this.s4 = 16,
    this.s5 = 20,
    this.s6 = 24,
    this.s8 = 32,
    this.s12 = 48,
  });

  /// Icon to text in a badge, dot to label.
  final double s1;

  /// Icon to label in buttons and nav, gap between buttons.
  final double s2;

  /// Gap between cards on mobile, label to value in a stat card.
  final double s3;

  /// Screen side padding on mobile, card padding.
  final double s4;
  final double s5;

  /// Header to first block, sheet padding.
  final double s6;
  final double s8;

  /// Bottom of a screen, between major regions.
  final double s12;

  static const AppSpacing standard = AppSpacing();

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) => this;
}

/// Radii and sizes. Buttons and inputs are 48 dp on phones (Flutter notes on the design canvas).
@immutable
class AppShape extends ThemeExtension<AppShape> {
  const AppShape({
    this.radiusXs = 4,
    this.radiusSm = 6,
    this.radiusMd = 8,
    this.radiusLg = 12,
    this.radiusXl = 16,
    this.radiusFull = 9999,
    this.minTapTarget = 48,
    this.controlHeight = 48,
    this.controlHeightSm = 40,
    this.controlHeightLg = 52,
    this.iconSm = 16,
    this.iconMd = 20,
    this.iconLg = 22,
    this.statusDot = 8,
    this.statusDotSm = 6,
    this.maxContentWidth = 560,
    this.navBarHeight = 72,
    this.headerHeight = 64,
  });

  /// Badges, tooltips, chart bars.
  final double radiusXs;

  /// Segmented items, menu items.
  final double radiusSm;

  /// Buttons, inputs, nav indicator.
  final double radiusMd;

  /// Cards, alerts. The largest radius on a screen.
  final double radiusLg;

  /// Bottom sheets and dialogs only.
  final double radiusXl;

  /// Avatars, dots, switches. Never buttons or cards.
  final double radiusFull;
  final double minTapTarget;
  final double controlHeight;

  /// In-card action buttons (home "Start irrigation").
  final double controlHeightSm;

  /// The one big primary button on a screen (Sign in).
  final double controlHeightLg;
  final double iconSm;
  final double iconMd;

  /// Nav bar icons.
  final double iconLg;
  final double statusDot;
  final double statusDotSm;

  /// Content column on tablets and in landscape, centred.
  final double maxContentWidth;
  final double navBarHeight;
  final double headerHeight;

  BorderRadius get cardRadius => BorderRadius.circular(radiusLg);
  BorderRadius get controlRadius => BorderRadius.circular(radiusMd);

  static const AppShape standard = AppShape();

  @override
  AppShape copyWith() => this;

  @override
  AppShape lerp(ThemeExtension<AppShape>? other, double t) => this;
}

/// Elevation comes from borders first. Shadows only on things that float (sheets, menus, toasts).
@immutable
class AppElevation extends ThemeExtension<AppElevation> {
  const AppElevation({required this.e1, required this.e2, required this.e3});

  /// Optional on light cards that sit on canvas; inputs.
  final List<BoxShadow> e1;

  /// Menus, popovers, toasts. Always with borderDefault.
  final List<BoxShadow> e2;

  /// Sheets and dialogs, over the overlay.
  final List<BoxShadow> e3;

  static const AppElevation light = AppElevation(
    e1: [BoxShadow(color: Color(0x0D09090B), offset: Offset(0, 1), blurRadius: 2)],
    e2: [
      BoxShadow(color: Color(0x1409090B), offset: Offset(0, 4), blurRadius: 12),
      BoxShadow(color: Color(0x0F09090B), offset: Offset(0, 1), blurRadius: 3),
    ],
    e3: [
      BoxShadow(color: Color(0x2409090B), offset: Offset(0, 16), blurRadius: 40),
      BoxShadow(color: Color(0x0F09090B), offset: Offset(0, 2), blurRadius: 6),
    ],
  );

  static const AppElevation dark = AppElevation(
    e1: [],
    e2: [BoxShadow(color: Color(0x80000000), offset: Offset(0, 8), blurRadius: 24)],
    e3: [BoxShadow(color: Color(0x99000000), offset: Offset(0, 20), blurRadius: 48)],
  );

  @override
  AppElevation copyWith() => this;

  @override
  AppElevation lerp(ThemeExtension<AppElevation>? other, double t) {
    if (other is! AppElevation) return this;
    return AppElevation(
      e1: BoxShadow.lerpList(e1, other.e1, t) ?? other.e1,
      e2: BoxShadow.lerpList(e2, other.e2, t) ?? other.e2,
      e3: BoxShadow.lerpList(e3, other.e3, t) ?? other.e3,
    );
  }
}
