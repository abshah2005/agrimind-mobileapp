import 'package:flutter/material.dart';

/// Material motion patterns, hand-written so no extra package is needed.
abstract final class AppPageTransitions {
  /// Fade through: for unrelated screens (tab roots, auth). Outgoing fades out fast, incoming
  /// fades in and scales up slightly from 92%.
  static Widget fadeThrough(Animation<double> animation, Animation<double> secondary, Widget child) {
    final fadeIn = CurvedAnimation(parent: animation, curve: const Interval(0.35, 1, curve: Curves.easeOutCubic));
    final scaleIn = Tween<double>(begin: 0.92, end: 1).animate(fadeIn);
    final fadeOut = CurvedAnimation(parent: secondary, curve: const Interval(0, 0.35, curve: Curves.easeInCubic));
    return FadeTransition(
      opacity: ReverseAnimation(fadeOut),
      child: FadeTransition(opacity: fadeIn, child: ScaleTransition(scale: scaleIn, child: child)),
    );
  }

  /// Shared axis (horizontal): for a child pushed from its parent (detail, settings).
  static Widget sharedAxis(Animation<double> animation, Animation<double> secondary, Widget child) {
    final inCurve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    final outCurve = CurvedAnimation(parent: secondary, curve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: const Offset(-0.08, 0)).animate(outCurve),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(
          CurvedAnimation(parent: secondary, curve: const Interval(0, 0.3)),
        ),
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(inCurve),
          child: FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: const Interval(0.3, 1)),
            child: child,
          ),
        ),
      ),
    );
  }
}
