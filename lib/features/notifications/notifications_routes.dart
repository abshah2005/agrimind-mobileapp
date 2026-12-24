/// Route paths owned by the notifications feature. The inbox sits under the Home tab, so it
/// keeps the navigation bar; the bell on Home opens it.
abstract final class NotificationsRoutes {
  static const String inboxSegment = 'notifications';
  static const String inbox = '/home/$inboxSegment';
  static const String settingsSegment = 'settings';
  static const String settings = '$inbox/$settingsSegment';

  /// "Know when your field needs you", full screen, outside the tabs.
  static const String permission = '/allow-notifications';
}
