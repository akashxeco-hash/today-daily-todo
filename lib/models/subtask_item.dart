import 'package:flutter/foundation.dart';

/// Immutable nested subtask belonging to a parent reminder.
@immutable
class SubtaskItem {
  const SubtaskItem({
    required this.id,
    required this.reminderId,
    required this.title,
    required this.isCompleted,
    required this.sortOrder,
  });

  final String id;
  final String reminderId;
  final String title;
  final bool isCompleted;
  final int sortOrder;

  SubtaskItem copyWith({
    String? id,
    String? reminderId,
    String? title,
    bool? isCompleted,
    int? sortOrder,
  }) {
    return SubtaskItem(
      id: id ?? this.id,
      reminderId: reminderId ?? this.reminderId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'reminder_id': reminderId,
        'title': title,
        'is_completed': isCompleted ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory SubtaskItem.fromMap(Map<String, Object?> map) => SubtaskItem(
        id: map['id'] as String,
        reminderId: map['reminder_id'] as String,
        title: map['title'] as String,
        isCompleted: (map['is_completed'] as int) == 1,
        sortOrder: map['sort_order'] as int,
      );
}
