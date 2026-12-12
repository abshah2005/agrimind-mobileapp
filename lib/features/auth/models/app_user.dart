import 'package:flutter/foundation.dart';

enum UserRole {
  farmer,
  government;

  static UserRole parse(String raw) => raw == 'government' ? UserRole.government : UserRole.farmer;
}

/// The signed-in person. Accounts are created by the agriculture department, so there is no
/// sign-up; a temporary password must be replaced first ([mustChangePassword]).
@immutable
class AppUser {
  const AppUser({
    required this.username,
    required this.name,
    required this.role,
    required this.mustChangePassword,
    this.farmerAddress,
  });

  final String username;
  final String name;
  final UserRole role;
  final bool mustChangePassword;

  /// The farmer's wallet address on the quota ledger. Null for government accounts.
  final String? farmerAddress;

  bool get isFarmer => role == UserRole.farmer;

  /// "AR" for "Ali Raza".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return username.isEmpty ? '?' : username[0].toUpperCase();
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  /// "0x7099…79C8".
  String? get shortAddress {
    final a = farmerAddress;
    if (a == null || a.length < 12) return a;
    return '${a.substring(0, 6)}…${a.substring(a.length - 4)}';
  }

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.username == username &&
      other.name == name &&
      other.role == role &&
      other.mustChangePassword == mustChangePassword &&
      other.farmerAddress == farmerAddress;

  @override
  int get hashCode => Object.hash(username, name, role, mustChangePassword, farmerAddress);
}
