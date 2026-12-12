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

  // Field details. Bounds mirror backend domain/fields.py.
  static const double maxAreaAcre = 1000;
  static const (double, double) pakistanLatitude = (23.5, 37.2);
  static const (double, double) pakistanLongitude = (60.8, 77.9);

  static String? fieldName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Give the field a name';
    if (v.length > 80) return 'Use at most 80 characters';
    return null;
  }

  static String? areaAcre(String? value) {
    final v = double.tryParse((value ?? '').trim());
    if (v == null) return 'Enter the size in acres, for example 2.5';
    if (v <= 0) return 'The size must be more than 0';
    if (v > maxAreaAcre) return 'At most ${maxAreaAcre.toStringAsFixed(0)} acres';
    return null;
  }

  static String? placeName(String? value) => (value ?? '').trim().length > 120 ? 'Use at most 120 characters' : null;

  /// Latitude and longitude are both empty (no location) or both set inside Pakistan.
  static String? latitude(String? lat, String? lon) => _coordinate(lat, lon, pakistanLatitude, 'Latitude');
  static String? longitude(String? lon, String? lat) => _coordinate(lon, lat, pakistanLongitude, 'Longitude');

  static String? _coordinate(String? value, String? other, (double, double) range, String name) {
    final v = (value ?? '').trim();
    final o = (other ?? '').trim();
    if (v.isEmpty && o.isEmpty) return null;
    if (v.isEmpty) return 'Enter both latitude and longitude, or neither';
    final n = double.tryParse(v);
    if (n == null) return 'Enter a number, for example ${range.$1 + 8}';
    if (n < range.$1 || n > range.$2) return '$name must be in Pakistan (${range.$1} to ${range.$2})';
    return null;
  }

  /// Planned water or fertilizer amount: a positive whole number.
  static String? amount(String? value) {
    final v = int.tryParse((value ?? '').replaceAll(',', '').trim());
    if (v == null || v <= 0) return 'Enter an amount above 0';
    return null;
  }
}
