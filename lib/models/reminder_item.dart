import 'package:flutter/foundation.dart';

import 'reminder_enums.dart';
import 'subtask_item.dart';

/// Immutable reminder item matching the full iOS 26 Apple Reminders model.
@immutable
class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.listId,
    required this.title,
    this.notes = '',
    this.url = '',
    this.dueDate,
    this.hasTime = false,
    this.repeatRule = RepeatRule.never,
    this.priority = ReminderPriority.none,
    this.isFlagged = false,
    this.isUrgent = false,
    this.isCompleted = false,
    this.completedAt,
    this.sectionId,
    required this.sortOrder,
    required this.createdAt,
    required this.notificationId,
    this.tags = const [],
    this.subtasks = const [],
  });

  final String id;
  final String listId;
  final String title;
  final String notes;
  final String url;
  final DateTime? dueDate;
  final bool hasTime;
  final RepeatRule repeatRule;
  final ReminderPriority priority;
  final bool isFlagged;
  final bool isUrgent;
  final bool isCompleted;
  final DateTime? completedAt;
  final String? sectionId;
  final int sortOrder;
  final DateTime createdAt;
  final int notificationId;
  final List<String> tags;
  final List<SubtaskItem> subtasks;

  bool get isOverdue {
    if (isCompleted || dueDate == null) return false;
    final now = DateTime.now();
    final due = dueDate!;
    if (hasTime) {
      return due.isBefore(now);
    }
    final todayStart = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.isBefore(todayStart);
  }

  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final due = dueDate!;
    return due.year == now.year && due.month == now.month && due.day == now.day;
  }

  DayTimeSlot get timeSlot {
    if (!hasTime || dueDate == null) return DayTimeSlot.morning;
    final h = dueDate!.hour;
    if (h < 12) return DayTimeSlot.morning;
    if (h < 17) return DayTimeSlot.afternoon;
    return DayTimeSlot.tonight;
  }

  int get completedSubtaskCount => subtasks.where((s) => s.isCompleted).length;

  ReminderItem copyWith({
    String? id,
    String? listId,
    String? title,
    String? notes,
    String? url,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? hasTime,
    RepeatRule? repeatRule,
    ReminderPriority? priority,
    bool? isFlagged,
    bool? isUrgent,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? sectionId,
    bool clearSectionId = false,
    int? sortOrder,
    DateTime? createdAt,
    int? notificationId,
    List<String>? tags,
    List<SubtaskItem>? subtasks,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      url: url ?? this.url,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      hasTime: clearDueDate ? false : (hasTime ?? this.hasTime),
      repeatRule: repeatRule ?? this.repeatRule,
      priority: priority ?? this.priority,
      isFlagged: isFlagged ?? this.isFlagged,
      isUrgent: isUrgent ?? this.isUrgent,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      sectionId: clearSectionId ? null : (sectionId ?? this.sectionId),
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      notificationId: notificationId ?? this.notificationId,
      tags: tags ?? this.tags,
      subtasks: subtasks ?? this.subtasks,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'list_id': listId,
        'title': title,
        'notes': notes,
        'url': url,
        'due_date_ms': dueDate?.millisecondsSinceEpoch,
        'has_time': hasTime ? 1 : 0,
        'repeat_rule': repeatRule.name,
        'priority': priority.value,
        'is_flagged': isFlagged ? 1 : 0,
        'is_urgent': isUrgent ? 1 : 0,
        'is_completed': isCompleted ? 1 : 0,
        'completed_at_ms': completedAt?.millisecondsSinceEpoch,
        'section_id': sectionId,
        'sort_order': sortOrder,
        'created_at_ms': createdAt.millisecondsSinceEpoch,
        'notification_id': notificationId,
      };

  factory ReminderItem.fromMap(
    Map<String, Object?> map, {
    List<String> tags = const [],
    List<SubtaskItem> subtasks = const [],
  }) {
    final dueMs = map['due_date_ms'] as int?;
    final completedMs = map['completed_at_ms'] as int?;
    return ReminderItem(
      id: map['id'] as String,
      listId: map['list_id'] as String,
      title: map['title'] as String,
      notes: (map['notes'] as String?) ?? '',
      url: (map['url'] as String?) ?? '',
      dueDate: dueMs == null ? null : DateTime.fromMillisecondsSinceEpoch(dueMs),
      hasTime: (map['has_time'] as int) == 1,
      repeatRule: RepeatRule.fromName(map['repeat_rule'] as String?),
      priority: ReminderPriority.fromValue(map['priority'] as int),
      isFlagged: (map['is_flagged'] as int) == 1,
      isUrgent: (map['is_urgent'] as int? ?? 0) == 1,
      isCompleted: (map['is_completed'] as int) == 1,
      completedAt: completedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(completedMs),
      sectionId: map['section_id'] as String?,
      sortOrder: map['sort_order'] as int,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at_ms'] as int),
      notificationId: map['notification_id'] as int,
      tags: tags,
      subtasks: subtasks,
    );
  }
}
