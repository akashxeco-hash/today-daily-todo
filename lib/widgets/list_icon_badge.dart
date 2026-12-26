import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/reminder_enums.dart';
import '../theme/apple_icons.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_typography.dart';

/// Circular SF-style colored icon badge used on Smart Lists, My Lists rows,
/// and the Add/Edit List preview header.
class ListIconBadge extends StatelessWidget {
  const ListIconBadge({
    super.key,
    required this.color,
    this.icon,
    this.size = 30.0,
    this.calendarDay,
    this.glow = false,
  });

  final Color color;
  final IconData? icon;
  final double size;
  final int? calendarDay;
  final bool glow;

  factory ListIconBadge.forCustom({
    Key? key,
    required String colorKey,
    required String iconKey,
    required bool isDark,
    double size = 30.0,
    bool glow = false,
  }) {
    return ListIconBadge(
      key: key,
      color: ApplePalette.swatchColor(colorKey, isDark),
      icon: AppleIcons.resolve(iconKey),
      size: size,
      glow: glow,
    );
  }

  factory ListIconBadge.forSmart({
    Key? key,
    required SmartListType type,
    required ApplePalette palette,
    double size = 32.0,
  }) {
    final nowDay = DateTime.now().day;
    return switch (type) {
      SmartListType.today => ListIconBadge(
          key: key,
          color: palette.blue,
          calendarDay: nowDay,
          size: size,
        ),
      SmartListType.scheduled => ListIconBadge(
          key: key,
          color: palette.red,
          icon: CupertinoIcons.calendar,
          size: size,
        ),
      SmartListType.all => ListIconBadge(
          key: key,
          color: palette.charcoal,
          icon: CupertinoIcons.tray_fill,
          size: size,
        ),
      SmartListType.flagged => ListIconBadge(
          key: key,
          color: palette.orange,
          icon: CupertinoIcons.flag_fill,
          size: size,
        ),
      SmartListType.urgent => ListIconBadge(
          key: key,
          color: const Color(0xFFEC6E96),
          icon: CupertinoIcons.alarm_fill,
          size: size,
        ),
      SmartListType.groceries => ListIconBadge(
          key: key,
          color: palette.green,
          icon: CupertinoIcons.cart_fill,
          size: size,
        ),
      SmartListType.completed => ListIconBadge(
          key: key,
          color: palette.slate,
          icon: CupertinoIcons.checkmark,
          size: size,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: glow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.42),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.1),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: calendarDay != null
          ? _LiveCalendarDayGlyph(day: calendarDay!, color: color, size: size)
          : Icon(
              icon ?? CupertinoIcons.list_bullet,
              size: size * 0.54,
              color: CupertinoColors.white,
            ),
    );
  }
}

/// Renders the authentic iOS circular Today calendar badge displaying the
/// live day-of-month number inside a crisp white mini-calendar glyph.
class _LiveCalendarDayGlyph extends StatelessWidget {
  const _LiveCalendarDayGlyph({
    required this.day,
    required this.color,
    required this.size,
  });

  final int day;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final boxW = size * 0.56;
    final boxH = size * 0.52;
    return Container(
      width: boxW,
      height: boxH,
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(size * 0.12),
      ),
      child: Column(
        children: [
          Container(
            height: boxH * 0.28,
            decoration: BoxDecoration(
              color: CupertinoColors.white.withValues(alpha: 0.35),
              border: Border(
                bottom: BorderSide(color: color, width: 1.2),
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(size * 0.12),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontFamily: AppleTypography.fontFamily,
                  fontSize: size * 0.27,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  color: color,
                  fontFeatures: AppleTypography.tabular,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
