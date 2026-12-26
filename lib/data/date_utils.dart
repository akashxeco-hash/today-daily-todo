import 'package:intl/intl.dart';

/// Utilities for local-timezone calendar keys, midnight rollover timing, and
/// Apple-style date formatting.
class DateKeyUtils {
  const DateKeyUtils._();

  static final DateFormat _keyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _fullDateFormat = DateFormat('EEEE, MMMM d');
  static final DateFormat _shortDateFormat = DateFormat('EEE, MMM d');

  /// Canonical storage key for a local calendar day (`yyyy-MM-dd`).
  static String keyFor(DateTime date) => _keyFormat.format(date);

  /// Today's local key.
  static String todayKey([DateTime? now]) => keyFor(now ?? DateTime.now());

  /// Yesterday's local key.
  static String yesterdayKey([DateTime? now]) {
    final reference = now ?? DateTime.now();
    final yesterday = DateTime(reference.year, reference.month, reference.day - 1);
    return keyFor(yesterday);
  }

  /// Parses a `yyyy-MM-dd` key back to a local midnight DateTime.
  static DateTime parseKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Apple eyebrow format, e.g. `Saturday, December 26`.
  static String fullDayAndDate(DateTime date) => _fullDateFormat.format(date);

  /// Compact date format for secondary labels, e.g. `Fri, Dec 25`.
  static String shortDayAndDate(DateTime date) => _shortDateFormat.format(date);

  /// Exact duration until the next local midnight plus a tiny 200ms safety
  /// cushion so the system clock has cleanly flipped over.
  static Duration durationUntilNextMidnight([DateTime? now]) {
    final current = now ?? DateTime.now();
    final nextMidnight = DateTime(
      current.year,
      current.month,
      current.day + 1,
    );
    return nextMidnight.difference(current) + const Duration(milliseconds: 200);
  }
}
