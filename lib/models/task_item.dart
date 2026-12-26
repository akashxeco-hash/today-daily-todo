import 'package:flutter/foundation.dart';

/// Immutable domain model representing a single daily task stored in SQLite.
@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.dateKey,
    required this.title,
    required this.isCompleted,
    required this.sortOrder,
    required this.createdAt,
    this.completedAt,
  });

  final String id;

  /// Local calendar day formatted as `yyyy-MM-dd` (e.g., `2026-12-26`).
  final String dateKey;
  final String title;
  final bool isCompleted;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime? completedAt;

  TaskItem copyWith({
    String? id,
    String? dateKey,
    String? title,
    bool? isCompleted,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return TaskItem(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'date_key': dateKey,
        'title': title,
        'is_completed': isCompleted ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': createdAt.millisecondsSinceEpoch,
        'completed_at': completedAt?.millisecondsSinceEpoch,
      };

  factory TaskItem.fromMap(Map<String, Object?> map) {
    final completedMs = map['completed_at'] as int?;
    return TaskItem(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      title: map['title'] as String,
      isCompleted: (map['is_completed'] as int) == 1,
      sortOrder: map['sort_order'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      completedAt: completedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(completedMs),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskItem &&
        other.id == id &&
        other.dateKey == dateKey &&
        other.title == title &&
        other.isCompleted == isCompleted &&
        other.sortOrder == sortOrder &&
        other.createdAt == createdAt &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        dateKey,
        title,
        isCompleted,
        sortOrder,
        createdAt,
        completedAt,
      );
}
