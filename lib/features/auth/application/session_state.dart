import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Who is using the app. The router reads this (through sessionProvider) to decide which
/// screens are reachable; no screen ever checks "am I signed in?" itself.
@immutable
sealed class SessionState {
  const SessionState();
}

final class Authenticated extends SessionState {
  const Authenticated(this.user);
  final AppUser user;

  @override
  bool operator ==(Object other) => other is Authenticated && other.user == user;

  @override
  int get hashCode => user.hashCode;
}

final class Unauthenticated extends SessionState {
  /// [reason] is shown once on the sign-in screen (e.g. "Your session ended").
  const Unauthenticated({this.reason});
  final String? reason;

  @override
  bool operator ==(Object other) => other is Unauthenticated && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}
