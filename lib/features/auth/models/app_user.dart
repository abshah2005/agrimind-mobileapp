import 'package:flutter/foundation.dart';

/// The language the backend renders notices in (`UserOut.preferred_language`). The app shows
/// those texts as sent and never translates them.
enum AppLanguage {
  en('en', 'English'),
  romanUrdu('roman_ur', 'Roman Urdu'),
  urdu('ur', 'اردو');

  const AppLanguage(this.code, this.label);

  final String code;
  final String label;

  /// Urdu script reads right to left.
  bool get isRtl => this == urdu;

  /// Farmers start in Roman Urdu; that is also the answer for a missing or unknown value.
  static AppLanguage parse(String? raw) =>
      AppLanguage.values.firstWhere((l) => l.code == raw, orElse: () => AppLanguage.romanUrdu);
}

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
    this.language = AppLanguage.romanUrdu,
    this.quietHoursStart,
    this.quietHoursEnd,
  });

  final String username;
  final String name;
  final UserRole role;
  final bool mustChangePassword;

  /// The farmer's current wallet on the quota ledger; null for government accounts. It can
  /// change (the department can move a farmer to a new wallet), so it is never the user's
  /// identity: [username] is (backend ADR-0023).
  final String? farmerAddress;

  final AppLanguage language;

  /// Quiet hours for non-urgent phone notifications, Pakistan time (0 to 23); both null = off.
  final int? quietHoursStart;
  final int? quietHoursEnd;

  bool get hasQuietHours => quietHoursStart != null && quietHoursEnd != null;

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
      other.farmerAddress == farmerAddress &&
      other.language == language &&
      other.quietHoursStart == quietHoursStart &&
      other.quietHoursEnd == quietHoursEnd;

  @override
  int get hashCode =>
      Object.hash(username, name, role, mustChangePassword, farmerAddress, language, quietHoursStart, quietHoursEnd);
}
