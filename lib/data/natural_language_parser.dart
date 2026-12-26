import '../models/reminder_enums.dart';

/// Result of parsing natural language date/time/repeat phrases out of a
/// reminder title (matching iOS 26 Reminders Screenshot 2:
/// "Water the plants at 7am every day" -> Title: "Water the plants").
class ParsedReminderInput {
  const ParsedReminderInput({
    required this.rawText,
    required this.cleanTitle,
    this.highlightStart,
    this.highlightEnd,
    this.dueDate,
    this.hasTime = false,
    this.repeatRule = RepeatRule.never,
  });

  final String rawText;
  final String cleanTitle;
  final int? highlightStart;
  final int? highlightEnd;
  final DateTime? dueDate;
  final bool hasTime;
  final RepeatRule repeatRule;

  bool get hasMatch =>
      highlightStart != null &&
      highlightEnd != null &&
      highlightEnd! > highlightStart!;
}

class NaturalLanguageParser {
  const NaturalLanguageParser._();

  static final RegExp _timePattern = RegExp(
    r'\b(?:at\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
    caseSensitive: false,
  );
  static final RegExp _dayWordPattern = RegExp(
    r'\b(today|tomorrow|tonight|this morning|this afternoon|this evening|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    caseSensitive: false,
  );
  static final RegExp _repeatPattern = RegExp(
    r'\b(every\s+day|daily|every\s+weekday|weekdays|every\s+weekend|weekends|every\s+week|weekly|every\s+month|monthly|every\s+year|yearly)\b',
    caseSensitive: false,
  );

  static ParsedReminderInput parse(String input, {DateTime? now}) {
    if (input.trim().isEmpty) {
      return ParsedReminderInput(rawText: input, cleanTitle: '');
    }

    final ref = now ?? DateTime.now();
    int? start;
    int? end;

    void expand(RegExpMatch m) {
      start = start == null ? m.start : (m.start < start! ? m.start : start);
      end = end == null ? m.end : (m.end > end! ? m.end : end);
    }

    DateTime targetDay = DateTime(ref.year, ref.month, ref.day);
    bool foundDay = false;
    bool foundTime = false;
    int hour = 9;
    int minute = 0;
    RepeatRule repeat = RepeatRule.never;

    final dayMatch = _dayWordPattern.firstMatch(input);
    if (dayMatch != null) {
      foundDay = true;
      expand(dayMatch);
      final word = dayMatch.group(1)!.toLowerCase();
      switch (word) {
        case 'today':
          break;
        case 'this morning':
          foundTime = true;
          hour = 9;
          break;
        case 'this afternoon':
          foundTime = true;
          hour = 14;
          break;
        case 'this evening':
        case 'tonight':
          foundTime = true;
          hour = 19;
          break;
        case 'tomorrow':
          targetDay = DateTime(ref.year, ref.month, ref.day + 1);
          break;
        default:
          const weekdays = {
            'monday': DateTime.monday,
            'tuesday': DateTime.tuesday,
            'wednesday': DateTime.wednesday,
            'thursday': DateTime.thursday,
            'friday': DateTime.friday,
            'saturday': DateTime.saturday,
            'sunday': DateTime.sunday,
          };
          final wanted = weekdays[word];
          if (wanted != null) {
            var delta = (wanted - ref.weekday) % 7;
            if (delta == 0) delta = 7;
            targetDay = DateTime(ref.year, ref.month, ref.day + delta);
          }
      }
    }

    final timeMatch = _timePattern.firstMatch(input);
    if (timeMatch != null) {
      final rawH = int.tryParse(timeMatch.group(1)!) ?? 9;
      final rawM = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
      final mer = timeMatch.group(3)!.toLowerCase();
      if (rawH >= 1 && rawH <= 12 && rawM >= 0 && rawM < 60) {
        foundTime = true;
        expand(timeMatch);
        hour = mer == 'pm' ? (rawH % 12) + 12 : (rawH % 12);
        minute = rawM;
      }
    }

    final repMatch = _repeatPattern.firstMatch(input);
    if (repMatch != null) {
      expand(repMatch);
      final raw = repMatch.group(1)!.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      repeat = switch (raw) {
        'every day' || 'daily' => RepeatRule.daily,
        'every weekday' || 'weekdays' => RepeatRule.weekdays,
        'every weekend' || 'weekends' => RepeatRule.weekends,
        'every week' || 'weekly' => RepeatRule.weekly,
        'every month' || 'monthly' => RepeatRule.monthly,
        'every year' || 'yearly' => RepeatRule.yearly,
        _ => RepeatRule.never,
      };
    }

    if (start == null || end == null) {
      return ParsedReminderInput(rawText: input, cleanTitle: input.trim());
    }

    // If only a time was mentioned (e.g. "at 7am every day") and it already passed
    // today, schedule it cleanly for Tomorrow just like Apple Reminders!
    if (!foundDay && foundTime) {
      final candidate = DateTime(ref.year, ref.month, ref.day, hour, minute);
      if (candidate.isBefore(ref)) {
        targetDay = DateTime(ref.year, ref.month, ref.day + 1);
      }
    }

    final due = foundTime
        ? DateTime(targetDay.year, targetDay.month, targetDay.day, hour, minute)
        : targetDay;

    final before = input.substring(0, start!).trim();
    final after = input.substring(end!).trim();
    final cleaned = [before, after].where((s) => s.isNotEmpty).join(' ').trim();

    return ParsedReminderInput(
      rawText: input,
      cleanTitle: cleaned.isEmpty ? input.trim() : cleaned,
      highlightStart: start,
      highlightEnd: end,
      dueDate: due,
      hasTime: foundTime,
      repeatRule: repeat,
    );
  }
}
