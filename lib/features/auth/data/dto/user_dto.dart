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

/// Wire format of `SessionOut` (POST /auth/login, POST /auth/password).
class SessionDto {
  const SessionDto({required this.token, required this.expiresIn, required this.user});

  factory SessionDto.fromJson(Json json) => SessionDto(
        token: json.str('token'),
        expiresIn: json.intOrNull('expires_in') ?? 0,
        user: UserDto.fromJson(json.obj('user')),
      );

  final String token;
  final int expiresIn;
  final UserDto user;
}
