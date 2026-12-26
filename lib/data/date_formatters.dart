import 'package:intl/intl.dart';

/// Apple Reminders-calibrated date/time formatting and grouping helpers.
class DateFormatters {
  const DateFormatters._();

  static final DateFormat _fullDate = DateFormat('EEEE, MMMM d');
  static final DateFormat _shortDate = DateFormat('EEE, MMM d');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _timeOnly = DateFormat('h:mm a');
  static final DateFormat _weekday = DateFormat('EEEE');
  static final DateFormat _dayMonth = DateFormat('MMM d');
  static final DateFormat _fullWithYear = DateFormat('MMM d, yyyy');

  /// Eyebrow format on Today view, e.g. `Saturday, December 26`.
  static String fullDayDate(DateTime date) => _fullDate.format(date);

  /// Short calendar format, e.g. `Sat, Dec 26`.
  static String shortDayDate(DateTime date) => _shortDate.format(date);

  /// Monthly calendar header, e.g. `December 2026`.
  static String monthYear(DateTime date) => _monthYear.format(date);

  /// Time label matching iOS Reminders, e.g. `9:30 AM`.
  static String time(DateTime date) => _timeOnly.format(date);

  /// Compact due badge text shown beneath a reminder title.
  static String dueBadge(DateTime due, {required bool hasTime, DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(due.year, due.month, due.day);
    final diff = target.difference(today).inDays;

    String dayPart;
    if (diff == 0) {
      dayPart = 'Today';
    } else if (diff == 1) {
      dayPart = 'Tomorrow';
    } else if (diff == -1) {
      dayPart = 'Yesterday';
    } else if (diff > 1 && diff < 7) {
      dayPart = _weekday.format(due);
    } else if (due.year == ref.year) {
      dayPart = _dayMonth.format(due);
    } else {
      dayPart = _fullWithYear.format(due);
    }

    if (hasTime) {
      return '$dayPart, ${_timeOnly.format(due)}';
    }
    return dayPart;
  }

  /// Section title used inside the chronological Scheduled timeline.
  static String scheduledSectionTitle(DateTime day, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(day.year, day.month, day.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff > 1 && diff < 7) return '${_weekday.format(day)} · ${_dayMonth.format(day)}';
    return _shortDate.format(day);
  }

  /// Strips time components to produce a pure local calendar date.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// True when [a] and [b] fall on the same local calendar day.
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Canonical month group label for far-future Scheduled items.
  static String monthSectionTitle(DateTime date) => _monthYear.format(date);
}
