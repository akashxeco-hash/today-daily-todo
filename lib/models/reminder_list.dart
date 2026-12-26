import 'package:flutter/foundation.dart';

import 'reminder_enums.dart';

/// Collapsible section inside a list (e.g., Produce/Frozen Foods inside
/// Groceries, or Alexandra/Connie columns inside Family Tasks).
@immutable
class ReminderSection {
  const ReminderSection({
    required this.id,
    required this.listId,
    required this.name,
    required this.sortOrder,
    this.isCollapsed = false,
  });

  final String id;
  final String listId;
  final String name;
  final int sortOrder;
  final bool isCollapsed;

  ReminderSection copyWith({
    String? name,
    int? sortOrder,
    bool? isCollapsed,
  }) {
    return ReminderSection(
      id: id,
      listId: listId,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      isCollapsed: isCollapsed ?? this.isCollapsed,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'list_id': listId,
        'name': name,
        'sort_order': sortOrder,
        'is_collapsed': isCollapsed ? 1 : 0,
      };

  factory ReminderSection.fromMap(Map<String, Object?> map) => ReminderSection(
        id: map['id'] as String,
        listId: map['list_id'] as String,
        name: map['name'] as String,
        sortOrder: map['sort_order'] as int,
        isCollapsed: (map['is_collapsed'] as int) == 1,
      );
}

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
    this.isGroceries = false,
    this.isShared = false,
    this.groupName,
    this.viewMode = ListViewMode.list,
  });

  final String id;
  final String name;
  final String colorKey;
  final String iconKey;
  final int sortOrder;
  final bool showCompleted;
  final SortOption sortOption;
  final bool isDefault;
  final bool isGroceries;
  final bool isShared;
  final String? groupName;
  final ListViewMode viewMode;

  ReminderList copyWith({
    String? id,
    String? name,
    String? colorKey,
    String? iconKey,
    int? sortOrder,
    bool? showCompleted,
    SortOption? sortOption,
    bool? isDefault,
    bool? isGroceries,
    bool? isShared,
    String? groupName,
    ListViewMode? viewMode,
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
      isGroceries: isGroceries ?? this.isGroceries,
      isShared: isShared ?? this.isShared,
      groupName: groupName ?? this.groupName,
      viewMode: viewMode ?? this.viewMode,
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
        'is_groceries': isGroceries ? 1 : 0,
        'is_shared': isShared ? 1 : 0,
        'group_name': groupName,
        'view_mode': viewMode.name,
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
        isGroceries: (map['is_groceries'] as int? ?? 0) == 1,
        isShared: (map['is_shared'] as int? ?? 0) == 1,
        groupName: map['group_name'] as String?,
        viewMode: ListViewMode.fromName(map['view_mode'] as String?),
      );
}
