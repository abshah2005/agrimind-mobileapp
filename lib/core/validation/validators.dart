/// Pure form validators. Each returns null when valid, else a message to show under the field.
/// Bounds mirror the backend (backend/app/api/schemas.py) so the farmer hears about a problem
/// before the request is sent; the backend still enforces them.
abstract final class Validators {
  static String? username(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your username';
    if (v.length > 64) return 'That username is too long';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  /// New password rules (backend: at least 8 characters, different from the current one).
  static String? newPassword(String? value, {String? current}) {
    if (value == null || value.isEmpty) return 'Choose a new password';
    if (value.length < 8) return 'Use at least 8 characters';
    if (value.length > 256) return 'Use at most 256 characters';
    if (current != null && value == current) return 'Choose a password different from the current one';
    return null;
  }

  static String? confirmPassword(String? value, String newPassword) {
    if (value == null || value.isEmpty) return 'Type the new password again';
    if (value != newPassword) return 'The passwords do not match';
    return null;
  }
}
