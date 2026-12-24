import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/ui.dart';
import '../../features/assistant/assistant.dart';
import '../../features/auth/auth.dart';
import '../../features/fields/fields.dart';
import '../../features/home/home.dart';
import '../../features/irrigation/irrigation.dart';
import '../../features/more/more.dart';
import '../../features/notifications/notifications.dart';
import '../../features/prices/prices.dart';
import '../../features/pump/pump.dart';
import '../../features/quota/quota.dart';
import '../shell/home_shell.dart';
import 'app_pages.dart';

/// THE access rule. Pure, so it is unit-tested exhaustively (test/app/router_redirect_test.dart).
/// Returns where to go instead of [location], or null to stay.
///
/// - session unknown (restoring)            → splash
/// - signed out                             → only public auth routes (else sign in)
/// - signed in with a temporary password    → change-password, nothing else
/// - signed in                              → kept out of splash, sign-in and the forced route
@visibleForTesting
String? redirectFor({required AsyncValue<SessionState> session, required String location}) {
  final atSplash = location == AuthRoutes.splash;

  final SessionState state;
  switch (session) {
    case AsyncData(:final value):
      state = value;
    case AsyncError():
      // Restoring failed (unreadable keystore): treat as signed out.
      state = const Unauthenticated();
    default:
      return atSplash ? null : AuthRoutes.splash;
  }

  switch (state) {
    case Unauthenticated():
      return AuthRoutes.publicRoutes.contains(location) ? null : AuthRoutes.login;
    case Authenticated(:final user) when user.mustChangePassword:
      return location == AuthRoutes.changePassword ? null : AuthRoutes.changePassword;
    case Authenticated():
      final outside = atSplash || AuthRoutes.publicRoutes.contains(location) || location == AuthRoutes.changePassword;
      return outside ? HomeRoutes.root : null;
  }
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  // Bumped when the session changes, so go_router re-runs the redirect.
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: AuthRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(session: ref.read(sessionProvider), location: state.matchedLocation),
    errorPageBuilder: (context, state) => AppPages.fadeThrough(
      state,
      Scaffold(
        body: Center(
          child: MessageState(
            icon: AppIcons.empty,
            title: 'Nothing here',
            message: 'This page does not exist.',
            actionLabel: 'Go home',
            onAction: () => context.go(HomeRoutes.root),
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/', redirect: (_, __) => HomeRoutes.root),
      GoRoute(
        path: NotificationsRoutes.permission,
        pageBuilder: (_, s) => AppPages.fadeThrough(s, const PushPermissionScreen()),
      ),
      GoRoute(path: AuthRoutes.splash, pageBuilder: (_, s) => AppPages.fadeThrough(s, const SplashScreen())),
      GoRoute(path: AuthRoutes.login, pageBuilder: (_, s) => AppPages.fadeThrough(s, const LoginScreen())),
      GoRoute(
        path: AuthRoutes.changePassword,
        pageBuilder: (_, s) => AppPages.fadeThrough(s, const ChangePasswordScreen(forced: true)),
      ),
      // Full screen, above the tab shell: the keyboard must not push the navigation bar up.
      GoRoute(
        path: AssistantRoutes.chat,
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, s) => AppPages.sharedAxis(s, const AssistantScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: HomeRoutes.root,
              pageBuilder: (_, s) => AppPages.fadeThrough(s, const HomeScreen()),
              routes: [
                GoRoute(
                  path: NotificationsRoutes.inboxSegment,
                  pageBuilder: (_, s) => AppPages.sharedAxis(s, const NotificationsScreen()),
                  routes: [
                    GoRoute(
                      path: NotificationsRoutes.settingsSegment,
                      pageBuilder: (_, s) => AppPages.sharedAxis(s, const NotificationSettingsScreen()),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: IrrigationRoutes.root, pageBuilder: (_, s) => AppPages.fadeThrough(s, const IrrigationScreen())),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: PumpRoutes.root, pageBuilder: (_, s) => AppPages.fadeThrough(s, const PumpScreen())),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: PricesRoutes.root, pageBuilder: (_, s) => AppPages.fadeThrough(s, const PricesScreen())),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: MoreRoutes.root,
              pageBuilder: (_, s) => AppPages.fadeThrough(s, const MoreScreen()),
              routes: [
                GoRoute(
                  path: MoreRoutes.passwordSegment,
                  pageBuilder: (_, s) => AppPages.sharedAxis(s, const ChangePasswordScreen(forced: false)),
                ),
                GoRoute(
                  path: AuthRoutes.devicesSegment,
                  pageBuilder: (_, s) => AppPages.sharedAxis(s, const DevicesScreen()),
                ),
                GoRoute(
                  path: FieldsRoutes.myFieldSegment,
                  pageBuilder: (_, s) => AppPages.sharedAxis(s, const MyFieldScreen()),
                ),
                GoRoute(
                  path: QuotaRoutes.myQuotaSegment,
                  pageBuilder: (_, s) => AppPages.sharedAxis(s, const MyQuotaScreen()),
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
