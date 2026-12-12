import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale from the design system, sized for the mobile screens. One family, Geist
/// (bundled under assets/fonts, so no runtime download); numbers use tabular figures so
/// values that update in place do not jitter. Read with `context.type`.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.pageTitle,
    required this.sectionTitle,
    required this.cardTitle,
    required this.statLg,
    required this.statMd,
    required this.statSm,
    required this.statUnit,
    required this.bodyLg,
    required this.body,
    required this.bodyStrong,
    required this.bodySm,
    required this.label,
    required this.caption,
    required this.button,
    required this.buttonSm,
    required this.navLabel,
    required this.badge,
    required this.mono,
  });

  /// 26/32 semibold: splash and sign-in title.
  final TextStyle display;

  /// 20/28 semibold: one per screen, the header title.
  final TextStyle pageTitle;

  /// 17/24 semibold: sheet titles, settings sections.
  final TextStyle sectionTitle;

  /// 15/20 semibold: card headings.
  final TextStyle cardTitle;

  /// 28/32: the one big number on a screen.
  final TextStyle statLg;

  /// 24/28: stat tiles.
  final TextStyle statMd;

  /// 20/28: secondary stats.
  final TextStyle statSm;

  /// 14/20 regular: the unit next to a stat ("%", "mm").
  final TextStyle statUnit;

  /// 15/22: lead paragraph under a title.
  final TextStyle bodyLg;
  final TextStyle body;
  final TextStyle bodyStrong;

  /// 13/18: card subtitles, helper text.
  final TextStyle bodySm;

  /// 12/16 medium: form labels, stat labels. Sentence case, never uppercase.
  final TextStyle label;

  /// 12/16 regular: footnotes, chart ticks, timestamps.
  final TextStyle caption;

  /// 15/20 medium: full-width buttons.
  final TextStyle button;

  /// 14/20 medium: in-card buttons and text actions.
  final TextStyle buttonSm;
  final TextStyle navLabel;

  /// 10/12 semibold: count badge.
  final TextStyle badge;

  /// Wallet addresses, ids, hashes. Never body copy.
  final TextStyle mono;

  static AppTypography build(Color primary, Color secondary) {
    TextStyle geist(double size, double height, FontWeight weight, {double tracking = 0, Color? color}) =>
        GoogleFonts.geist(
          fontSize: size,
          height: height / size,
          fontWeight: weight,
          letterSpacing: tracking * size,
          color: color ?? primary,
        );
    const tabular = [FontFeature.tabularFigures()];

    return AppTypography(
      display: geist(26, 32, FontWeight.w600, tracking: -0.02),
      pageTitle: geist(20, 28, FontWeight.w600, tracking: -0.02),
      sectionTitle: geist(17, 24, FontWeight.w600, tracking: -0.01),
      cardTitle: geist(15, 20, FontWeight.w600),
      statLg: geist(28, 32, FontWeight.w600, tracking: -0.02).copyWith(fontFeatures: tabular),
      statMd: geist(24, 28, FontWeight.w600, tracking: -0.02).copyWith(fontFeatures: tabular),
      statSm: geist(20, 28, FontWeight.w600, tracking: -0.01).copyWith(fontFeatures: tabular),
      statUnit: geist(14, 20, FontWeight.w400, color: secondary),
      bodyLg: geist(15, 22, FontWeight.w400, color: secondary),
      body: geist(14, 20, FontWeight.w400),
      bodyStrong: geist(14, 20, FontWeight.w500),
      bodySm: geist(13, 18, FontWeight.w400, color: secondary),
      label: geist(12, 16, FontWeight.w500, color: secondary),
      caption: geist(12, 16, FontWeight.w400, color: secondary),
      button: geist(15, 20, FontWeight.w500),
      buttonSm: geist(14, 20, FontWeight.w500),
      navLabel: geist(12, 16, FontWeight.w500),
      badge: geist(10, 12, FontWeight.w600).copyWith(fontFeatures: tabular),
      mono: GoogleFonts.geistMono(fontSize: 12, height: 16 / 12, color: secondary),
    );
  }

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      display: l(display, other.display),
      pageTitle: l(pageTitle, other.pageTitle),
      sectionTitle: l(sectionTitle, other.sectionTitle),
      cardTitle: l(cardTitle, other.cardTitle),
      statLg: l(statLg, other.statLg),
      statMd: l(statMd, other.statMd),
      statSm: l(statSm, other.statSm),
      statUnit: l(statUnit, other.statUnit),
      bodyLg: l(bodyLg, other.bodyLg),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      bodySm: l(bodySm, other.bodySm),
      label: l(label, other.label),
      caption: l(caption, other.caption),
      button: l(button, other.button),
      buttonSm: l(buttonSm, other.buttonSm),
      navLabel: l(navLabel, other.navLabel),
      badge: l(badge, other.badge),
      mono: l(mono, other.mono),
    );
  }
}
