import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity/connectivity_provider.dart';
import '../core/design/app_theme.dart';
import '../core/design/tokens.dart';
import '../core/network/app_update_gate.dart';
import '../core/prefs/local_prefs.dart';
import '../core/widgets/env_ribbon.dart';
import '../core/widgets/offline_banner.dart';
import 'push_coordinator.dart';
import 'router/app_router.dart';
import 'update_required_screen.dart';

/// Composition only: theme, router and app-wide chrome.
class AgriMindApp extends ConsumerWidget {
  const AgriMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'AgriMind',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      themeAnimationDuration: AppTheme.motion.large,
      themeAnimationCurve: AppTheme.motion.inPlace,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        // An app build the backend no longer accepts: nothing but the update screen.
        final update = ref.watch(appUpdateGateProvider);
        if (update != null) return _AppChrome(child: UpdateRequiredScreen(reason: update));
        return _AppChrome(child: PushCoordinator(child: child ?? const SizedBox.shrink()));
      },
    );
  }
}

/// Status bar icons that match the theme, the offline strip, the env ribbon, and text scaling
/// capped at 1.3× (the design is checked up to that size).
class _AppChrome extends ConsumerWidget {
  const _AppChrome({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final dark = context.isDark;
    final offline = !(ref.watch(connectivityStatusProvider).value ?? true);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: context.colors.surface,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: MediaQuery(
        data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: 1.3)),
        child: EnvRibbon(
          child: Column(
            children: [
              const OfflineBanner(),
              // While the banner shows it owns the status-bar inset, so screens below must not
              // pad for it a second time.
              Expanded(
                child: MediaQuery.removePadding(context: context, removeTop: offline, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
