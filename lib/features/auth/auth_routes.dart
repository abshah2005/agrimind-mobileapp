/// Route paths owned by the auth feature.
abstract final class AuthRoutes {
  static const String splash = '/splash';
  static const String login = '/login';

  /// Forced after signing in with a temporary password (no nav bar, no way around it).
  static const String changePassword = '/change-password';

  /// Signed-in devices, under the More tab.
  static const String devicesSegment = 'devices';
  static const String devices = '/more/$devicesSegment';

  /// Reachable while signed out.
  static const Set<String> publicRoutes = {login};
}
