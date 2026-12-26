import 'package:flutter/foundation.dart';

import 'reminder_enums.dart';

/// Immutable model representing a user-defined (or default) Reminders list.
@immutable
class ReminderList {
  const ReminderList({
    required this.id,
    required this.name,
    required this.colorKey,
    required this.iconKey,
    required this.sortOrder,
    this.showCompleted = false,
    this.sortOption = SortOption.manual,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String colorKey;
  final String iconKey;
  final int sortOrder;
  final bool showCompleted;
  final SortOption sortOption;
  final bool isDefault;

  ReminderList copyWith({
    String? id,
    String? name,
    String? colorKey,
    String? iconKey,
    int? sortOrder,
    bool? showCompleted,
    SortOption? sortOption,
    bool? isDefault,
  }) {
    return ReminderList(
      id: id ?? this.id,
      name: name ?? this.name,
      colorKey: colorKey ?? this.colorKey,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      showCompleted: showCompleted ?? this.showCompleted,
      sortOption: sortOption ?? this.sortOption,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'color_key': colorKey,
        'icon_key': iconKey,
        'sort_order': sortOrder,
        'show_completed': showCompleted ? 1 : 0,
        'sort_option': sortOption.name,
        'is_default': isDefault ? 1 : 0,
      };

  factory ReminderList.fromMap(Map<String, Object?> map) => ReminderList(
        id: map['id'] as String,
        name: map['name'] as String,
        colorKey: map['color_key'] as String,
        iconKey: map['icon_key'] as String,
        sortOrder: map['sort_order'] as int,
        showCompleted: (map['show_completed'] as int) == 1,
        sortOption: SortOption.fromName(map['sort_option'] as String?),
        isDefault: (map['is_default'] as int) == 1,
      );
}
