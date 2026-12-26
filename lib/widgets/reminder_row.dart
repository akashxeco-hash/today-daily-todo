import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import 'reminder_checkbox.dart';

/// Complete 1:1 Apple Reminders row anatomy supporting:
/// - Circular ring-and-dot checkbox with spring pop
/// - Multi-select mode checkbox
/// - Inline-editable title with priority bangs (`!`, `!!`, `!!!`)
/// - Notes, URL pill, due date/time badge (red when overdue), repeat icon, `#tag` pills
/// - Flag icon, expandable inline subtasks drawer, focused `(i)` info button
/// - 3-action elastic swipe left: Details (#8E8E93), Flag (#FF9500), Delete (#FF3B30)
/// - Full-swipe-to-delete with smooth height collapse
class ReminderRow extends StatefulWidget {
  const ReminderRow({
    super.key,
    required this.reminder,
    required this.accentColor,
    required this.isEditing,
    required this.focusToken,
    required this.showSeparator,
    required this.onToggleComplete,
    required this.onTitleChanged,
    required this.onCommit,
    required this.onRequestFocus,
    required this.onOpenDetails,
    required this.onToggleFlag,
    required this.onDelete,
    required this.onToggleSubtask,
    this.listBadgeLabel,
    this.listBadgeColor,
    this.selectionMode = false,
    this.isSelected = false,
    this.onToggleSelect,
    this.isDragging = false,
    this.enableSwipe = true,
  });

  final ReminderItem reminder;
  final Color accentColor;
  final bool isEditing;
  final int focusToken;
  final bool showSeparator;
  final VoidCallback onToggleComplete;
  final ValueChanged<String> onTitleChanged;
  final void Function({required bool createNextAfter}) onCommit;
  final VoidCallback onRequestFocus;
  final VoidCallback onOpenDetails;
  final VoidCallback onToggleFlag;
  final VoidCallback onDelete;
  final ValueChanged<String> onToggleSubtask;
  final String? listBadgeLabel;
  final Color? listBadgeColor;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelect;
  final bool isDragging;
  final bool enableSwipe;

  @override
  State<ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends State<ReminderRow>
    with TickerProviderStateMixin {
  static const double _actionWidth = 216.0; // Details 72 + Flag 72 + Delete 72
  static const double _fullSwipeThreshold = 268.0;

  late final TextEditingController _textCtrl;
  late final FocusNode _focusNode;
  late final AnimationController _swipeCtrl;
  late final AnimationController _collapseCtrl;

  bool _subtasksExpanded = false;
  bool _crossedFullSwipe = false;
  bool _isDeleting = false;
  bool _suppressBlur = false;
  int _lastSeenToken = -1;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.reminder.title);
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent)
      ..addListener(_handleFocusChange);
    _swipeCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
    _collapseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );

    if (widget.isEditing) {
      _lastSeenToken = widget.focusToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(ReminderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && _textCtrl.text != widget.reminder.title) {
      _textCtrl.text = widget.reminder.title;
    }
    if (widget.isEditing && widget.focusToken != _lastSeenToken) {
      _lastSeenToken = widget.focusToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
          _textCtrl.selection = TextSelection.collapsed(
            offset: _textCtrl.text.length,
          );
        }
      });
    } else if (!widget.isEditing && _focusNode.hasFocus) {
      _suppressBlur = true;
      _focusNode.unfocus();
      _suppressBlur = false;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _textCtrl.dispose();
    _swipeCtrl.dispose();
    _collapseCtrl.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _textCtrl.text.isEmpty) {
      widget.onCommit(createNextAfter: false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _snapSwipe(0.0);
      widget.onRequestFocus();
    } else if (!_suppressBlur && !_isDeleting) {
      widget.onCommit(createNextAfter: false);
    }
  }

  void _handleTextChanged(String raw) {
    if (raw.contains('\n')) {
      final clean = raw.replaceAll('\n', '');
      _textCtrl.value = TextEditingValue(
        text: clean,
        selection: TextSelection.collapsed(offset: clean.length),
      );
      widget.onTitleChanged(clean);
      _suppressBlur = true;
      widget.onCommit(createNextAfter: clean.trim().isNotEmpty);
      _suppressBlur = false;
      return;
    }
    widget.onTitleChanged(raw);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.enableSwipe || widget.selectionMode || _isDeleting || _focusNode.hasFocus) {
      return;
    }
    final cur = _swipeCtrl.value;
    double next = cur + details.delta.dx;
    if (next > 0) {
      next = cur + details.delta.dx * 0.16;
    } else if (next < -_fullSwipeThreshold) {
      final extra = (-next) - _fullSwipeThreshold;
      next = -(_fullSwipeThreshold + extra * 0.36);
    }
    _swipeCtrl.value = next;

    final crossed = next <= -_fullSwipeThreshold;
    if (crossed != _crossedFullSwipe) {
      _crossedFullSwipe = crossed;
      AppleHaptics.medium();
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!widget.enableSwipe || widget.selectionMode || _isDeleting) return;
    final vx = details.primaryVelocity ?? 0.0;
    final x = _swipeCtrl.value;

    if (x <= -_fullSwipeThreshold || vx < -1700) {
      _runDeleteCollapse();
      return;
    }
    if (x < -_actionWidth * 0.38 || vx < -340) {
      _snapSwipe(-_actionWidth, velocity: vx / 450.0);
    } else {
      _snapSwipe(0.0, velocity: vx / 450.0);
    }
    _crossedFullSwipe = false;
  }

  void _snapSwipe(double target, {double velocity = 0.0}) {
    _swipeCtrl.animateWith(
      SpringSimulation(
        AppleSprings.interactive,
        _swipeCtrl.value,
        target,
        velocity,
      ),
    );
  }

  Future<void> _runDeleteCollapse() async {
    if (_isDeleting) return;
    _isDeleting = true;
    _suppressBlur = true;
    if (_focusNode.hasFocus) _focusNode.unfocus();
    AppleHaptics.medium();

    final width = context.size?.width ?? 360.0;
    _swipeCtrl.animateWith(
      SpringSimulation(AppleSprings.snappy, _swipeCtrl.value, -width, -3.5),
    );
    await _collapseCtrl.animateTo(
      0.0,
      duration: const Duration(milliseconds: 230),
      curve: AppleSprings.smoothOut,
    );
    if (mounted) widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final r = widget.reminder;
    final showInfo = _focusNode.hasFocus || widget.isEditing;

    return SizeTransition(
      sizeFactor: CurvedAnimation(
        parent: _collapseCtrl,
        curve: AppleSprings.smoothOut,
      ),
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _collapseCtrl,
        child: ClipRect(
          child: Stack(
            children: [
              // 3-action Apple swipe tray: Details (#8E8E93), Flag (#FF9500), Delete (#FF3B30).
              if (widget.enableSwipe && !widget.selectionMode)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _swipeCtrl,
                    builder: (context, _) {
                      final dx = _swipeCtrl.value;
                      if (dx >= 0) return const SizedBox.shrink();
                      final reveal = (-dx).clamp(0.0, double.infinity);
                      final fullSwipe = reveal >= _fullSwipeThreshold;

                      if (fullSwipe) {
                        return Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _runDeleteCollapse,
                            child: Container(
                              width: reveal,
                              color: palette.red,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 24),
                              child: Text(
                                'Delete',
                                style: AppleTypography.body(CupertinoColors.white)
                                    .copyWith(fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
                        );
                      }

                      final scale = (reveal / _actionWidth).clamp(0.0, 1.4);
                      final thirdW = (reveal / 3.0).clamp(0.0, 120.0);
                      return Align(
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SwipeActionTile(
                              width: thirdW,
                              color: palette.slate,
                              label: 'Details',
                              icon: CupertinoIcons.ellipsis,
                              showLabel: scale > 0.55,
                              onTap: () {
                                _snapSwipe(0.0);
                                widget.onOpenDetails();
                              },
                            ),
                            _SwipeActionTile(
                              width: thirdW,
                              color: palette.orange,
                              label: r.isFlagged ? 'Unflag' : 'Flag',
                              icon: r.isFlagged
                                  ? CupertinoIcons.flag_slash_fill
                                  : CupertinoIcons.flag_fill,
                              showLabel: scale > 0.55,
                              onTap: () {
                                AppleHaptics.light();
                                _snapSwipe(0.0);
                                widget.onToggleFlag();
                              },
                            ),
                            _SwipeActionTile(
                              width: thirdW,
                              color: palette.red,
                              label: 'Delete',
                              icon: CupertinoIcons.trash_fill,
                              showLabel: scale > 0.55,
                              onTap: _runDeleteCollapse,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

              // Foreground sliding reminder card row.
              AnimatedBuilder(
                animation: _swipeCtrl,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_swipeCtrl.value, 0),
                  child: child,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  onTap: () {
                    if (_swipeCtrl.value < -12) {
                      _snapSwipe(0.0);
                      return;
                    }
                    if (widget.selectionMode) {
                      AppleHaptics.selection();
                      widget.onToggleSelect?.call();
                      return;
                    }
                    if (!_focusNode.hasFocus) {
                      _focusNode.requestFocus();
                    }
                  },
                  child: ColoredBox(
                    color: widget.isDragging
                        ? palette.secondaryElevated
                        : palette.groupedCanvas,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: widget.selectionMode
                                    ? _SelectCircle(
                                        selected: widget.isSelected,
                                        color: palette.blue,
                                        ringColor: palette.checkboxRing,
                                        onTap: () {
                                          AppleHaptics.selection();
                                          widget.onToggleSelect?.call();
                                        },
                                      )
                                    : ReminderCheckbox(
                                        checked: r.isCompleted,
                                        accentColor: widget.accentColor,
                                        semanticLabel: r.title.isEmpty
                                            ? 'New reminder checkbox'
                                            : r.title,
                                        onChanged: () {
                                          if (_swipeCtrl.value < -12) {
                                            _snapSwipe(0.0);
                                            return;
                                          }
                                          widget.onToggleComplete();
                                        },
                                      ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildTitleLine(palette, r),
                                      if (r.notes.trim().isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          r.notes.trim(),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppleTypography.notes(
                                            palette.labelSecondary,
                                          ),
                                        ),
                                      ],
                                      if (r.url.trim().isNotEmpty) ...[
                                        const SizedBox(height: 5),
                                        _UrlPill(
                                          url: r.url.trim(),
                                          palette: palette,
                                        ),
                                      ],
                                      if (_hasMetadata(r)) ...[
                                        const SizedBox(height: 5),
                                        _buildMetadataWrap(palette, r),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              // Trailing indicators: orange flag, subtasks chevron, (i) info.
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (r.subtasks.isNotEmpty && !showInfo)
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          AppleHaptics.selection();
                                          setState(
                                            () => _subtasksExpanded =
                                                !_subtasksExpanded,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${r.completedSubtaskCount}/${r.subtasks.length}',
                                                style: AppleTypography.footnote(
                                                  palette.labelSecondary,
                                                ).copyWith(
                                                  fontFeatures:
                                                      AppleTypography.tabular,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              AnimatedRotation(
                                                turns: _subtasksExpanded
                                                    ? 0.25
                                                    : 0.0,
                                                duration: const Duration(
                                                  milliseconds: 220,
                                                ),
                                                curve:
                                                    AppleSprings.subtleBounce,
                                                child: Icon(
                                                  CupertinoIcons.chevron_right,
                                                  size: 13,
                                                  color: palette.labelTertiary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    if (r.isFlagged) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        CupertinoIcons.flag_fill,
                                        size: 15,
                                        color: palette.orange,
                                      ),
                                    ],
                                    if (showInfo && !widget.selectionMode) ...[
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          AppleHaptics.light();
                                          _focusNode.unfocus();
                                          widget.onOpenDetails();
                                        },
                                        child: Icon(
                                          CupertinoIcons.info_circle,
                                          size: 22,
                                          color: palette.blue,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Expandable inline nested subtasks drawer.
                        AnimatedSize(
                          duration: const Duration(milliseconds: 250),
                          curve: AppleSprings.smoothOut,
                          child: _subtasksExpanded && r.subtasks.isNotEmpty
                              ? Padding(
                                  padding: const EdgeInsets.only(
                                    left: 34,
                                    right: 14,
                                    bottom: 6,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (final sub in r.subtasks)
                                        Row(
                                          children: [
                                            ReminderCheckbox(
                                              checked: sub.isCompleted,
                                              accentColor: widget.accentColor,
                                              size: 19,
                                              onChanged: () =>
                                                  widget.onToggleSubtask(sub.id),
                                            ),
                                            Expanded(
                                              child: Text(
                                                sub.title,
                                                style: AppleTypography.notes(
                                                  sub.isCompleted
                                                      ? palette.labelSecondary
                                                      : palette.labelPrimary,
                                                ).copyWith(
                                                  decoration: sub.isCompleted
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : TextDecoration.none,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (widget.showSeparator && !widget.isDragging)
                          Padding(
                            padding: const EdgeInsets.only(left: 46),
                            child: Container(
                              height: ApplePalette.hairline,
                              color: palette.separator,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleLine(ApplePalette palette, ReminderItem r) {
    final dimmed = r.isCompleted;
    final titleColor = dimmed ? palette.labelSecondary : palette.labelPrimary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r.priority != ReminderPriority.none && !_focusNode.hasFocus)
          Padding(
            padding: const EdgeInsets.only(right: 4, top: 0.5),
            child: Text(
              r.priority.bangs,
              style: AppleTypography.body(
                dimmed ? palette.labelTertiary : widget.accentColor,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        Expanded(
          child: CupertinoTextField(
            controller: _textCtrl,
            focusNode: _focusNode,
            padding: EdgeInsets.zero,
            decoration: null,
            maxLines: null,
            minLines: 1,
            readOnly: widget.selectionMode,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            cursorColor: palette.blue,
            placeholder: 'New Reminder',
            placeholderStyle: AppleTypography.body(palette.labelTertiary),
            style: AppleTypography.body(titleColor).copyWith(
              decoration:
                  dimmed ? TextDecoration.lineThrough : TextDecoration.none,
              decorationColor: palette.labelSecondary,
            ),
            onChanged: _handleTextChanged,
            onSubmitted: (val) {
              _suppressBlur = true;
              widget.onCommit(createNextAfter: val.trim().isNotEmpty);
              _suppressBlur = false;
            },
          ),
        ),
      ],
    );
  }

  bool _hasMetadata(ReminderItem r) =>
      r.dueDate != null ||
      r.repeatRule != RepeatRule.never ||
      r.tags.isNotEmpty ||
      widget.listBadgeLabel != null;

  Widget _buildMetadataWrap(ApplePalette palette, ReminderItem r) {
    final overdue = r.isOverdue;
    final dateColor = overdue ? palette.red : palette.labelSecondary;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (r.dueDate != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.calendar, size: 12.5, color: dateColor),
              const SizedBox(width: 3.5),
              Text(
                DateFormatters.dueBadge(r.dueDate!, hasTime: r.hasTime),
                style: AppleTypography.footnote(dateColor).copyWith(
                  fontFeatures: AppleTypography.tabular,
                ),
              ),
              if (r.repeatRule != RepeatRule.never) ...[
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.repeat,
                  size: 12,
                  color: palette.labelSecondary,
                ),
              ],
            ],
          ),
        for (final tag in r.tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
            decoration: BoxDecoration(
              color: palette.pillFill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '#$tag',
              style: AppleTypography.caption(palette.labelSecondary),
            ),
          ),
        if (widget.listBadgeLabel != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  color: widget.listBadgeColor ?? palette.blue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                widget.listBadgeLabel!,
                style: AppleTypography.caption(palette.labelSecondary),
              ),
            ],
          ),
      ],
    );
  }
}

class _SwipeActionTile extends StatelessWidget {
  const _SwipeActionTile({
    required this.width,
    required this.color,
    required this.label,
    required this.icon,
    required this.showLabel,
    required this.onTap,
  });

  final double width;
  final Color color;
  final String label;
  final IconData icon;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        color: color,
        alignment: Alignment.center,
        child: showLabel
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: CupertinoColors.white),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: AppleTypography.caption(CupertinoColors.white),
                  ),
                ],
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle({
    required this.selected,
    required this.color,
    required this.ringColor,
    required this.onTap,
  });

  final bool selected;
  final Color color;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 23,
            height: 23,
            decoration: BoxDecoration(
              color: selected ? color : const Color(0x00000000),
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? color : ringColor,
                width: 1.6,
              ),
            ),
            child: selected
                ? const Icon(
                    CupertinoIcons.checkmark,
                    size: 13.5,
                    color: CupertinoColors.white,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _UrlPill extends StatelessWidget {
  const _UrlPill({
    required this.url,
    required this.palette,
  });

  final String url;
  final ApplePalette palette;

  String get _display {
    try {
      final uri = Uri.parse(url.startsWith('http') ? url : 'https://$url');
      if (uri.host.isNotEmpty) return uri.host.replaceFirst('www.', '');
    } catch (_) {}
    return url;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.blue.withValues(alpha: palette.isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.link, size: 12, color: palette.blue),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppleTypography.caption(palette.blue)
                  .copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
