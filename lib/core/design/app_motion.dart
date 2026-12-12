import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Durations and curves. `context.motion` returns [reduced] when the phone asks for reduced
/// motion (Settings > Accessibility > Remove animations), so every animation collapses to zero.
@immutable
class AppMotion {
  const AppMotion({
    required this.micro,
    required this.standard,
    required this.large,
    required this.stagger,
    required this.staggerCap,
    this.enter = Curves.easeOutCubic,
    this.exit = Curves.easeInCubic,
    this.inPlace = Curves.easeInOutCubic,
    this.pressScale = 0.97,
  });

  /// Press feedback, toggles.
  final Duration micro;

  /// Most transitions: state switches, page fades.
  final Duration standard;

  /// Sheets, large layout changes, theme cross-fade.
  final Duration large;

  /// Delay between items of a list entrance.
  final Duration stagger;

  /// Total stagger never exceeds this, however long the list.
  final Duration staggerCap;
  final Curve enter;
  final Curve exit;
  final Curve inPlace;
  final double pressScale;

  bool get isReduced => standard == Duration.zero;

  static const AppMotion standardSet = AppMotion(
    micro: Duration(milliseconds: 120),
    standard: Duration(milliseconds: 250),
    large: Duration(milliseconds: 400),
    stagger: Duration(milliseconds: 40),
    staggerCap: Duration(milliseconds: 300),
  );

  static const AppMotion reduced = AppMotion(
    micro: Duration.zero,
    standard: Duration.zero,
    large: Duration.zero,
    stagger: Duration.zero,
    staggerCap: Duration.zero,
    pressScale: 1,
  );

  Duration staggerFor(int index) {
    final d = stagger * index;
    return d > staggerCap ? staggerCap : d;
  }
}
