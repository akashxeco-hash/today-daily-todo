/// Smart list categories shown on the iOS 26 Apple Reminders Home dashboard.
enum SmartListType {
  today,
  scheduled,
  all,
  flagged,
  urgent,
  groceries,
  completed;

  String get title => switch (this) {
        SmartListType.today => 'Today',
        SmartListType.scheduled => 'Scheduled',
        SmartListType.all => 'All',
        SmartListType.flagged => 'Flagged',
        SmartListType.urgent => 'Urgent',
        SmartListType.groceries => 'Groceries',
        SmartListType.completed => 'Completed',
      };
}

/// Time-of-day grouping used inside the Today view (Screenshot 1).
enum DayTimeSlot {
  morning('Morning'),
  afternoon('Afternoon'),
  tonight('Tonight');

  const DayTimeSlot(this.label);
  final String label;
}

/// Display layout toggle for custom lists (List vs Kanban Columns — Screenshot 8).
enum ListViewMode {
  list,
  columns;

  static ListViewMode fromName(String? raw) {
    return raw == 'columns' ? ListViewMode.columns : ListViewMode.list;
  }
}

/// Reminder priority tiers matching Apple Reminders' `!`, `!!`, `!!!`.
enum ReminderPriority {
  none(0, 'None', ''),
  low(1, 'Low', '!'),
  medium(2, 'Medium', '!!'),
  high(3, 'High', '!!!');

  const ReminderPriority(this.value, this.label, this.bangs);

  final int value;
  final String label;
  final String bangs;

  static ReminderPriority fromValue(int value) {
    return ReminderPriority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => ReminderPriority.none,
    );
  }
}

/// Repeat recurrence rules matching Apple Reminders Inspector options.
enum RepeatRule {
  never('Never'),
  daily('Daily'),
  weekdays('Weekdays'),
  weekends('Weekends'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  const RepeatRule(this.label);
  final String label;

  static RepeatRule fromName(String? raw) {
    return RepeatRule.values.firstWhere(
      (r) => r.name == raw,
      orElse: () => RepeatRule.never,
    );
  }

  DateTime? nextOccurrence(DateTime base) {
    switch (this) {
      case RepeatRule.never:
        return null;
      case RepeatRule.daily:
        return DateTime(base.year, base.month, base.day + 1, base.hour, base.minute);
      case RepeatRule.weekdays:
        var next = DateTime(base.year, base.month, base.day + 1, base.hour, base.minute);
        while (next.weekday == DateTime.saturday || next.weekday == DateTime.sunday) {
          next = DateTime(next.year, next.month, next.day + 1, next.hour, next.minute);
        }
        return next;
      case RepeatRule.weekends:
        var next = DateTime(base.year, base.month, base.day + 1, base.hour, base.minute);
        while (next.weekday != DateTime.saturday && next.weekday != DateTime.sunday) {
          next = DateTime(next.year, next.month, next.day + 1, next.hour, next.minute);
        }
        return next;
      case RepeatRule.weekly:
        return DateTime(base.year, base.month, base.day + 7, base.hour, base.minute);
      case RepeatRule.monthly:
        final targetMonth = base.month + 1;
        final year = base.year + ((targetMonth - 1) ~/ 12);
        final month = ((targetMonth - 1) % 12) + 1;
        final maxDay = DateTime(year, month + 1, 0).day;
        return DateTime(year, month, base.day.clamp(1, maxDay), base.hour, base.minute);
      case RepeatRule.yearly:
        final year = base.year + 1;
        final maxDay = DateTime(year, base.month + 1, 0).day;
        return DateTime(year, base.month, base.day.clamp(1, maxDay), base.hour, base.minute);
    }
  }
}

/// Sort order options exposed in the list `...` popover menu.
enum SortOption {
  manual('Manual'),
  dueDate('Due Date'),
  creationDate('Creation Date'),
  priority('Priority'),
  title('Title');

  const SortOption(this.label);
  final String label;

  static SortOption fromName(String? raw) {
    return SortOption.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => SortOption.manual,
    );
  }
}
