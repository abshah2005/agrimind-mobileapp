import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/app_motion.dart';
import '../../core/design/app_page_transitions.dart';

/// Page builders for every route: no MaterialPageRoute slide anywhere.
abstract final class AppPages {
  /// Unrelated screens: tab roots, auth.
  static Page<void> fadeThrough(GoRouterState state, Widget child) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: child,
        transitionDuration: AppMotion.standardSet.standard,
        reverseTransitionDuration: AppMotion.standardSet.standard,
        transitionsBuilder: (context, animation, secondary, child) =>
            MediaQuery.maybeDisableAnimationsOf(context) ?? false
                ? child
                : AppPageTransitions.fadeThrough(animation, secondary, child),
      );

  /// A child pushed from its parent (detail, settings).
  static Page<void> sharedAxis(GoRouterState state, Widget child) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: child,
        transitionDuration: AppMotion.standardSet.large,
        reverseTransitionDuration: AppMotion.standardSet.standard,
        transitionsBuilder: (context, animation, secondary, child) =>
            MediaQuery.maybeDisableAnimationsOf(context) ?? false
                ? child
                : AppPageTransitions.sharedAxis(animation, secondary, child),
      );
}
