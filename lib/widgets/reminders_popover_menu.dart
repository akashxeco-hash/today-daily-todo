import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/reminder_enums.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Displays an authentic frosted iOS pull-down popover menu anchored beneath
/// the top-right `...` circular button in List Detail views.
Future<void> showRemindersMenuPopover({
  required BuildContext context,
  required bool showCompleted,
  required SortOption currentSort,
  required bool isCustomList,
  required bool canDeleteList,
  required VoidCallback onToggleShowCompleted,
  required ValueChanged<SortOption> onSelectSort,
  required VoidCallback onSelectReminders,
  String? viewModeLabel,
  VoidCallback? onToggleViewMode,
  VoidCallback? onShowListInfo,
  VoidCallback? onDeleteList,
}) {
  final topPadding = MediaQuery.viewPaddingOf(context).top;
  return showCupertinoDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0x1E000000),
    builder: (dialogCtx) => _RemindersMenuOverlay(
      topOffset: topPadding + 48,
      showCompleted: showCompleted,
      currentSort: currentSort,
      isCustomList: isCustomList,
      canDeleteList: canDeleteList,
      onToggleShowCompleted: () {
        Navigator.of(dialogCtx).pop();
        onToggleShowCompleted();
      },
      onSelectSort: (opt) {
        Navigator.of(dialogCtx).pop();
        onSelectSort(opt);
      },
      onSelectReminders: () {
        Navigator.of(dialogCtx).pop();
        onSelectReminders();
      },
      viewModeLabel: viewModeLabel,
      onToggleViewMode: onToggleViewMode == null
          ? null
          : () {
              Navigator.of(dialogCtx).pop();
              onToggleViewMode();
            },
      onShowListInfo: onShowListInfo == null
          ? null
          : () {
              Navigator.of(dialogCtx).pop();
              onShowListInfo();
            },
      onDeleteList: onDeleteList == null
          ? null
          : () {
              Navigator.of(dialogCtx).pop();
              onDeleteList();
            },
    ),
  );
}

class _RemindersMenuOverlay extends StatefulWidget {
  const _RemindersMenuOverlay({
    required this.topOffset,
    required this.showCompleted,
    required this.currentSort,
    required this.isCustomList,
    required this.canDeleteList,
    required this.onToggleShowCompleted,
    required this.onSelectSort,
    required this.onSelectReminders,
    this.viewModeLabel,
    this.onToggleViewMode,
    this.onShowListInfo,
    this.onDeleteList,
  });

  final double topOffset;
  final bool showCompleted;
  final SortOption currentSort;
  final bool isCustomList;
  final bool canDeleteList;
  final VoidCallback onToggleShowCompleted;
  final ValueChanged<SortOption> onSelectSort;
  final VoidCallback onSelectReminders;
  final String? viewModeLabel;
  final VoidCallback? onToggleViewMode;
  final VoidCallback? onShowListInfo;
  final VoidCallback? onDeleteList;

  @override
  State<_RemindersMenuOverlay> createState() => _RemindersMenuOverlayState();
}

class _RemindersMenuOverlayState extends State<_RemindersMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _sortExpanded = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final curved = CurvedAnimation(parent: _ctrl, curve: AppleSprings.subtleBounce);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.only(top: widget.topOffset, right: 14),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved),
            alignment: Alignment.topRight,
            child: FadeTransition(
              opacity: _ctrl,
              child: GestureDetector(
                onTap: () {},
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      width: 248,
                      decoration: BoxDecoration(
                        color: palette.elevatedCard.withValues(
                          alpha: palette.isDark ? 0.88 : 0.92,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: palette.glassBorder,
                          width: ApplePalette.hairline,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF000000).withValues(alpha: 0.22),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.isCustomList && widget.onShowListInfo != null) ...[
                            _MenuItemRow(
                              label: 'Show List Info',
                              icon: CupertinoIcons.info_circle,
                              color: palette.labelPrimary,
                              onTap: widget.onShowListInfo!,
                            ),
                            _divider(palette),
                          ],
                          _MenuItemRow(
                            label: 'Select Reminders',
                            icon: CupertinoIcons.checkmark_circle,
                            color: palette.labelPrimary,
                            onTap: widget.onSelectReminders,
                          ),
                          if (widget.viewModeLabel != null &&
                              widget.onToggleViewMode != null) ...[
                            _divider(palette),
                            _MenuItemRow(
                              label: widget.viewModeLabel!,
                              icon: CupertinoIcons.rectangle_split_3x1,
                              color: palette.labelPrimary,
                              onTap: widget.onToggleViewMode!,
                            ),
                          ],
                          _divider(palette),
                          _MenuItemRow(
                            label: 'Sort By',
                            subtitle: widget.currentSort.label,
                            icon: CupertinoIcons.arrow_up_arrow_down,
                            color: palette.labelPrimary,
                            trailingIcon: _sortExpanded
                                ? CupertinoIcons.chevron_down
                                : CupertinoIcons.chevron_right,
                            onTap: () {
                              AppleHaptics.selection();
                              setState(() => _sortExpanded = !_sortExpanded);
                            },
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: AppleSprings.smoothOut,
                            child: _sortExpanded
                                ? ColoredBox(
                                    color: palette.pillFill,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (final opt in SortOption.values) ...[
                                          _SortOptionRow(
                                            label: opt.label,
                                            selected: opt == widget.currentSort,
                                            palette: palette,
                                            onTap: () {
                                              AppleHaptics.selection();
                                              widget.onSelectSort(opt);
                                            },
                                          ),
                                          if (opt != SortOption.values.last)
                                            _divider(palette),
                                        ],
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          _divider(palette),
                          _MenuItemRow(
                            label: widget.showCompleted
                                ? 'Hide Completed'
                                : 'Show Completed',
                            icon: widget.showCompleted
                                ? CupertinoIcons.eye_slash
                                : CupertinoIcons.eye,
                            color: palette.labelPrimary,
                            onTap: widget.onToggleShowCompleted,
                          ),
                          if (widget.canDeleteList && widget.onDeleteList != null) ...[
                            Container(
                              height: 6,
                              color: palette.pillFill,
                            ),
                            _MenuItemRow(
                              label: 'Delete List',
                              icon: CupertinoIcons.trash,
                              color: palette.red,
                              onTap: widget.onDeleteList!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider(ApplePalette palette) => Container(
        height: ApplePalette.hairline,
        color: palette.separator.withValues(alpha: 0.65),
      );
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.subtitle,
    this.trailingIcon,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final IconData? trailingIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppleHaptics.selection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppleTypography.body(color).copyWith(fontSize: 16),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppleTypography.caption(palette.labelSecondary),
                    ),
                ],
              ),
            ),
            Icon(trailingIcon ?? icon, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}

class _SortOptionRow extends StatelessWidget {
  const _SortOptionRow({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ApplePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9.5),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: selected
                  ? Icon(
                      CupertinoIcons.checkmark,
                      size: 14,
                      color: palette.blue,
                    )
                  : null,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppleTypography.subheadline(palette.labelPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
