/// Number formatting for farmers: plain digits, comma thousands, units spelled the way the
/// design shows them. Pure, so it is unit-tested.
abstract final class Fmt {
  /// 9250 → "9,250".
  static String grouped(num value) {
    final negative = value < 0;
    final digits = value.abs().round().toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return '${negative ? '-' : ''}$out';
  }

  /// One decimal, trailing ".0" dropped: 23.0 → "23", 1.34 → "1.3".
  static String decimal(double value, {int places = 1}) {
    final s = value.toStringAsFixed(places);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  /// Compact litres: 6920000 → "6.92M L", 12500 → "12,500 L".
  static String litres(num value) {
    final v = value.abs();
    if (v >= 1000000) return '${_trim((value / 1000000).toStringAsFixed(2))}M L';
    return '${grouped(value)} L';
  }

  /// "Rs 9,250".
  static String rupees(num value) => 'Rs ${grouped(value)}';

  /// 4 h 29 min · 12 min · under a minute.
  static String duration(Duration d) {
    final minutes = d.inMinutes;
    if (minutes < 1) return 'under a minute';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  /// How long ago: "just now", "5 min ago", "2 h ago", "3 days ago".
  static String ago(DateTime then, DateTime now) {
    final d = now.difference(then);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return d.inDays == 1 ? '1 day ago' : '${d.inDays} days ago';
  }

  static String _trim(String s) => s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}
