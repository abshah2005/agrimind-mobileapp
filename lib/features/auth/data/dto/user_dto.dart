import '../../../../core/network/json.dart';

/// Wire format of `UserOut` (GET /auth/me, and inside SessionOut).
class UserDto {
  const UserDto({
    required this.username,
    required this.name,
    required this.role,
    required this.mustChangePassword,
    this.farmerAddress,
  });

  factory UserDto.fromJson(Json json) => UserDto(
        username: json.str('username'),
        name: json.str('name'),
        role: json.str('role'),
        mustChangePassword: json.boolOrNull('must_change_password') ?? false,
        farmerAddress: json.strOrNull('farmer_address'),
      );

  final String username;
  final String name;
  final String role;
  final bool mustChangePassword;
  final String? farmerAddress;

  Json toJson() => {
        'username': username,
        'name': name,
        'role': role,
        'must_change_password': mustChangePassword,
        'farmer_address': farmerAddress,
      };
}

/// Wire format of `SessionOut` (POST /auth/login, /auth/refresh, /auth/password).
class SessionDto {
  const SessionDto({
    required this.token,
    required this.expiresIn,
    required this.user,
    required this.userJson,
    this.sessionId,
    this.refreshToken,
    this.refreshExpiresIn,
  });

  factory SessionDto.fromJson(Json json) => SessionDto(
        token: json.str('token'),
        expiresIn: json.intOrNull('expires_in') ?? 900,
        user: UserDto.fromJson(json.obj('user')),
        userJson: json.obj('user'),
        sessionId: json.strOrNull('session_id'),
        refreshToken: json.strOrNull('refresh_token'),
        refreshExpiresIn: json.intOrNull('refresh_expires_in'),
      );

  /// The access token (15 minutes).
  final String token;
  final int expiresIn;
  final UserDto user;

  /// The user object exactly as sent, so fields added by later backends survive in storage.
  final Json userJson;
  final String? sessionId;

  /// Rotating refresh token for this phone. Null only when a refresh was answered from the
  /// grace window (never on sign-in).
  final String? refreshToken;
  final int? refreshExpiresIn;
}

/// Wire format of `AuthSessionOut` (GET /auth/sessions).
class DeviceSessionDto {
  const DeviceSessionDto(this.json);

  factory DeviceSessionDto.fromJson(Json json) {
    json.str('session_id');
    json.dateTime('last_used_at');
    return DeviceSessionDto(json);
  }

  final Json json;
}
