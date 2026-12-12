/// JSON helpers for hand-written DTOs. With `strict-casts` on, every field is read explicitly;
/// these keep that readable and give a clear [FormatException] when the backend shape drifts.
library;

typedef Json = Map<String, dynamic>;

extension JsonRead on Json {
  T _req<T>(String key) {
    final value = this[key];
    if (value is T) return value;
    throw FormatException('Expected "$key" to be $T, got ${value.runtimeType}.');
  }

  String str(String key) => _req<String>(key);
  String? strOrNull(String key) => this[key] as String?;
  bool boolean(String key) => _req<bool>(key);
  bool? boolOrNull(String key) => this[key] as bool?;

  /// Numbers via `num`: JSON has one number type, so 70.0 may arrive as 70.
  int integer(String key) => _req<num>(key).toInt();
  int? intOrNull(String key) => (this[key] as num?)?.toInt();
  double dbl(String key) => _req<num>(key).toDouble();
  double? dblOrNull(String key) => (this[key] as num?)?.toDouble();

  Json obj(String key) => _req<Map<String, dynamic>>(key);
  Json? objOrNull(String key) => this[key] as Map<String, dynamic>?;

  List<Json> objList(String key) => (this[key] as List<dynamic>? ?? const <dynamic>[]).cast<Map<String, dynamic>>();

  /// ISO 8601 timestamp from the API (always UTC).
  DateTime dateTime(String key) => DateTime.parse(str(key)).toUtc();
  DateTime? dateTimeOrNull(String key) {
    final raw = strOrNull(key);
    return raw == null ? null : DateTime.parse(raw).toUtc();
  }
}

/// Casts a decoded response body to [Json], failing loudly if the server sent something else.
Json asJson(Object? body) {
  if (body is Map<String, dynamic>) return body;
  throw FormatException('Expected a JSON object, got ${body.runtimeType}.');
}
