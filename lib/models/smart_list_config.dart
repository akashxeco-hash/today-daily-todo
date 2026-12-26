import 'package:flutter/foundation.dart';

import 'reminder_enums.dart';

/// Persisted visibility and ordering state for each Smart List tile.
@immutable
class SmartListConfig {
  const SmartListConfig({
    required this.type,
    required this.isVisible,
    required this.sortOrder,
  });

  final SmartListType type;
  final bool isVisible;
  final int sortOrder;

  SmartListConfig copyWith({
    bool? isVisible,
    int? sortOrder,
  }) {
    return SmartListConfig(
      type: type,
      isVisible: isVisible ?? this.isVisible,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'smart_type': type.name,
        'is_visible': isVisible ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory SmartListConfig.fromMap(Map<String, Object?> map) {
    final name = map['smart_type'] as String;
    final type = SmartListType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => SmartListType.all,
    );
    return SmartListConfig(
      type: type,
      isVisible: (map['is_visible'] as int) == 1,
      sortOrder: map['sort_order'] as int,
    );
  }

  static List<SmartListConfig> defaults() => [
        for (var i = 0; i < SmartListType.values.length; i++)
          SmartListConfig(
            type: SmartListType.values[i],
            isVisible: true,
            sortOrder: i,
          ),
      ];
}
