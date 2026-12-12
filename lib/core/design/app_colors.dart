import 'package:flutter/material.dart';

import 'palette.dart';

/// One status family (success, warning, danger, info): text/icon colour, badge fill,
/// alert outline and the solid dot/series colour. `solid` is never used for text.
@immutable
class StatusColors {
  const StatusColors({required this.fg, required this.bg, required this.border, required this.solid});

  final Color fg;
  final Color bg;
  final Color border;
  final Color solid;

  static StatusColors lerp(StatusColors a, StatusColors b, double t) => StatusColors(
        fg: Color.lerp(a.fg, b.fg, t)!,
        bg: Color.lerp(a.bg, b.bg, t)!,
        border: Color.lerp(a.border, b.border, t)!,
        solid: Color.lerp(a.solid, b.solid, t)!,
      );
}

/// Semantic colour roles, named as in the design system. Read with `context.colors`.
///
/// Contrast (measured in the design system): textPrimary 17:1 / 16:1, textSecondary 7.7:1,
/// textTertiary ≥4.8:1 on surface (the minimum for any readable text). textDisabled fails
/// 4.5:1 on purpose and is for disabled controls only. Status `solid` colours are fills.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.subtle,
    required this.muted,
    required this.overlay,
    required this.borderSubtle,
    required this.borderDefault,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textInverse,
    required this.brandSolid,
    required this.brandSolidHover,
    required this.brandSolidActive,
    required this.brandText,
    required this.brandSubtle,
    required this.focusRing,
    required this.success,
    required this.warning,
    required this.danger,
    required this.dangerSolidHover,
    required this.info,
    required this.chart1,
    required this.chart2,
    required this.chart3,
    required this.chartThreshold,
    required this.chartGrid,
    required this.onDanger,
  });

  /// Page background behind everything.
  final Color canvas;

  /// Cards, inputs, nav bar. The one surface colour.
  final Color surface;

  /// Inset areas: segmented track, empty states, ghost hover, selected nav indicator.
  final Color subtle;

  /// Pressed ghost items, active segment, skeletons.
  final Color muted;

  /// Scrim behind sheets and dialogs.
  final Color overlay;
  final Color borderSubtle;
  final Color borderDefault;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;

  /// Text on brandSolid (the primary button).
  final Color textInverse;
  final Color brandSolid;
  final Color brandSolidHover;
  final Color brandSolidActive;

  /// Links, active nav icon, selected tab text.
  final Color brandText;
  final Color brandSubtle;
  final Color focusRing;
  final StatusColors success;
  final StatusColors warning;
  final StatusColors danger;
  final Color dangerSolidHover;
  final StatusColors info;

  /// Primary series: soil moisture, the model.
  final Color chart1;

  /// Comparison series: baseline, last season.
  final Color chart2;
  final Color chart3;

  /// Dashed threshold lines.
  final Color chartThreshold;
  final Color chartGrid;

  /// Text on danger.solid (4.8:1 in both themes).
  final Color onDanger;

  static const AppColors light = AppColors(
    canvas: Palette.zinc50,
    surface: Palette.white,
    subtle: Palette.zinc100,
    muted: Palette.zinc200,
    overlay: Color(0x6609090B),
    borderSubtle: Palette.zinc150,
    borderDefault: Palette.zinc200,
    borderStrong: Palette.zinc300,
    textPrimary: Palette.zinc900,
    textSecondary: Palette.zinc600,
    textTertiary: Palette.zinc500,
    textDisabled: Palette.zinc400,
    textInverse: Palette.white,
    brandSolid: Palette.green700,
    brandSolidHover: Palette.green800,
    brandSolidActive: Palette.green900,
    brandText: Palette.green700,
    brandSubtle: Palette.green50,
    focusRing: Color(0x6615803D),
    success: StatusColors(fg: Palette.green700, bg: Palette.green50, border: Palette.green200, solid: Palette.green600),
    warning: StatusColors(fg: Palette.amber700, bg: Palette.amber50, border: Palette.amber200, solid: Palette.amber500),
    danger: StatusColors(fg: Palette.red700, bg: Palette.red50, border: Palette.red200, solid: Palette.red600),
    dangerSolidHover: Palette.red700,
    info: StatusColors(fg: Palette.blue700, bg: Palette.blue50, border: Palette.blue200, solid: Palette.blue600),
    chart1: Palette.blue600,
    chart2: Palette.zinc400,
    chart3: Palette.orange600,
    chartThreshold: Palette.amber500,
    chartGrid: Palette.zinc150,
    onDanger: Palette.white,
  );

  static const AppColors dark = AppColors(
    canvas: Palette.zinc950,
    surface: Palette.zinc925,
    subtle: Palette.zinc900,
    muted: Palette.zinc800,
    overlay: Color(0xA6000000),
    borderSubtle: Palette.zinc875,
    borderDefault: Palette.zinc750,
    borderStrong: Palette.zinc700,
    textPrimary: Palette.zinc100Dark,
    textSecondary: Palette.zinc400,
    textTertiary: Palette.zinc550,
    textDisabled: Palette.zinc600,
    textInverse: Palette.green950,
    brandSolid: Palette.mint,
    brandSolidHover: Palette.mintLight,
    brandSolidActive: Palette.mintDark,
    brandText: Palette.green400,
    brandSubtle: Color(0x143DD68C),
    focusRing: Color(0x803DD68C),
    success:
        StatusColors(fg: Palette.green400, bg: Color(0x1A22C55E), border: Color(0x4022C55E), solid: Palette.green500),
    warning:
        StatusColors(fg: Palette.amber400, bg: Color(0x1AF59E0B), border: Color(0x40F59E0B), solid: Palette.amber500),
    danger: StatusColors(fg: Palette.red400, bg: Color(0x1AEF4444), border: Color(0x40EF4444), solid: Palette.red600),
    dangerSolidHover: Palette.red700,
    info: StatusColors(fg: Palette.blue400, bg: Color(0x1A3B82F6), border: Color(0x403B82F6), solid: Palette.blue500),
    chart1: Palette.blue450,
    chart2: Palette.zinc500,
    chart3: Palette.orange400,
    chartThreshold: Palette.amber500,
    chartGrid: Palette.zinc850,
    onDanger: Palette.white,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      subtle: c(subtle, other.subtle),
      muted: c(muted, other.muted),
      overlay: c(overlay, other.overlay),
      borderSubtle: c(borderSubtle, other.borderSubtle),
      borderDefault: c(borderDefault, other.borderDefault),
      borderStrong: c(borderStrong, other.borderStrong),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      textDisabled: c(textDisabled, other.textDisabled),
      textInverse: c(textInverse, other.textInverse),
      brandSolid: c(brandSolid, other.brandSolid),
      brandSolidHover: c(brandSolidHover, other.brandSolidHover),
      brandSolidActive: c(brandSolidActive, other.brandSolidActive),
      brandText: c(brandText, other.brandText),
      brandSubtle: c(brandSubtle, other.brandSubtle),
      focusRing: c(focusRing, other.focusRing),
      success: StatusColors.lerp(success, other.success, t),
      warning: StatusColors.lerp(warning, other.warning, t),
      danger: StatusColors.lerp(danger, other.danger, t),
      dangerSolidHover: c(dangerSolidHover, other.dangerSolidHover),
      info: StatusColors.lerp(info, other.info, t),
      chart1: c(chart1, other.chart1),
      chart2: c(chart2, other.chart2),
      chart3: c(chart3, other.chart3),
      chartThreshold: c(chartThreshold, other.chartThreshold),
      chartGrid: c(chartGrid, other.chartGrid),
      onDanger: c(onDanger, other.onDanger),
    );
  }
}
