import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// THE date rule: only this file formats or parses calendar dates and converts API times.
///
/// The API sends instants in UTC and calendar dates as `yyyy-MM-dd`. Farmers see Pakistan
/// time (UTC+5, no daylight saving), whatever timezone the phone is set to.
@immutable
class DayKey implements Comparable<DayKey> {
  const DayKey._(this.year, this.month, this.day);

  factory DayKey.fromDate(DateTime d) => DayKey._(d.year, d.month, d.day);

  /// The Pakistan calendar day an instant falls on.
  factory DayKey.ofInstant(DateTime instant) => DayKey.fromDate(PkTime.of(instant));

  /// Parses `yyyy-MM-dd`. Throws [FormatException] on anything else.
  factory DayKey.parse(String value) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (m == null) throw FormatException('Not a yyyy-MM-dd date: "$value"');
    final d = DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    if (d.month != int.parse(m[2]!) || d.day != int.parse(m[3]!)) {
      throw FormatException('Not a real date: "$value"');
    }
    return DayKey.fromDate(d);
  }

  final int year;
  final int month;
  final int day;

  String get value =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  DateTime get asUtcDate => DateTime.utc(year, month, day);
  int get weekday => asUtcDate.weekday;

  DayKey addDays(int days) => DayKey.fromDate(asUtcDate.add(Duration(days: days)));
  int daysUntil(DayKey other) => other.asUtcDate.difference(asUtcDate).inDays;

  static const List<String> _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

  /// "Friday 11 Dec" (the home header).
  String get longLabel => '${_weekdays[weekday - 1]} $day ${_months[month - 1]}';

  /// "11 Dec".
  String get shortLabel => '$day ${_months[month - 1]}';

  /// "Dec 2026".
  String get monthYearLabel => '${_months[month - 1]} $year';

  /// "Fri".
  String get weekdayShort => _weekdays[weekday - 1].substring(0, 3);

  @override
  int compareTo(DayKey other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is DayKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Pakistan wall-clock time for API instants.
abstract final class PkTime {
  /// A DateTime whose fields read as Pakistan wall-clock time. Use it for display only.
  static DateTime of(DateTime instant) => instant.toUtc().add(AppConfig.pakistanUtcOffset);

  /// "16:59".
  static String hm(DateTime instant) {
    final t = of(instant);
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  /// "11 Dec, 16:16".
  static String dayTime(DateTime instant) => '${DayKey.ofInstant(instant).shortLabel}, ${hm(instant)}';
}

/// Injectable clock so tests can pin "now".
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today in Pakistan. Rolls over at Pakistan midnight while the app stays open.
class TodayController extends Notifier<DayKey> {
  Timer? _timer;

  @override
  DayKey build() {
    final now = ref.watch(clockProvider)();
    final today = DayKey.ofInstant(now);
    final pkNow = PkTime.of(now);
    final untilMidnight = DateTime.utc(pkNow.year, pkNow.month, pkNow.day + 1).difference(pkNow);
    _timer?.cancel();
    _timer = Timer(untilMidnight + const Duration(seconds: 1), () => ref.invalidateSelf());
    ref.onDispose(() => _timer?.cancel());
    return today;
  }
}

final todayProvider = NotifierProvider<TodayController, DayKey>(TodayController.new);
