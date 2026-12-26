import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../providers/reminders_providers.dart';
import '../sheets/list_editor_sheet.dart';
import '../sheets/new_reminder_sheet.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/reminder_checkbox.dart';
import '../widgets/reminder_row.dart';
import '../widgets/reminders_popover_menu.dart';
import '../widgets/undo_glass_pill.dart';
import 'urgent_alarm_screen.dart';

/// Unified iOS 26 Liquid Glass List Detail screen delivering:
/// - Screenshot 1: Today grouped into Morning / Afternoon / Tonight + dotted rows
/// - Screenshot 3: Groceries / sectioned lists with collapsible headers + dotted rows
/// - Screenshot 8: Columns (Kanban board) view toggleable via `•••` menu
/// - Screenshot 4: Instant Urgent Alarm preview/trigger for urgent items
class ListDetailScreen extends ConsumerStatefulWidget {
  const ListDetailScreen({
    super.key,
    required this.target,
  });

  final ListViewTarget target;

  @override
  ConsumerState<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends ConsumerState<ListDetailScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showSearch = false;
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _openUrgentAlarm(ReminderItem r) {
    final notifier = ref.read(remindersProvider.notifier);
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => UrgentAlarmScreen(
          reminder: r,
          onSnooze: () => notifier.snoozeReminder(r.id),
          onStop: () => notifier.toggleComplete(r.id, forceComplete: true),
        ),
      ),
    );
  }

  void _confirmDeleteList(String listId, String listName) {
    final notifier = ref.read(remindersProvider.notifier);
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Delete "$listName"?'),
        content: const Text(
          'This will permanently delete this list and all reminders inside it.',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await notifier.deleteList(listId);
              if (mounted) Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openNewReminder(
    RemindersState state,
    Color accentColor, {
    String? sectionId,
    DateTime? dueDate,
  }) {
    final notifier = ref.read(remindersProvider.notifier);
    final listId = widget.target.customListId ?? state.defaultList.id;
    showNewReminderSheet(
      context: context,
      lists: state.lists,
      defaultListId: listId,
      initialSectionId: sectionId,
      initialDueDate: dueDate ??
          (widget.target.smartType == SmartListType.today
              ? DateFormatters.dateOnly(DateTime.now())
              : null),
      initialUrgent: widget.target.smartType == SmartListType.urgent,
      onCreate: notifier.createReminder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final state = ref.watch(remindersProvider);
    final notifier = ref.read(remindersProvider.notifier);
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom > 0
        ? MediaQuery.viewInsetsOf(context).bottom
        : MediaQuery.viewPaddingOf(context).bottom;

    final customList = widget.target.isCustom
        ? state.listById(widget.target.customListId!)
        : null;
    final sections = customList != null
        ? state.sectionsForList(customList.id)
        : const <ReminderSection>[];

    final title = widget.target.isCustom
        ? (customList?.name ?? 'Reminders')
        : widget.target.isSmart
            ? widget.target.smartType!.title
            : '#${widget.target.tagName}';

    final accentColor = widget.target.isCustom && customList != null
        ? ApplePalette.swatchColor(customList.colorKey, palette.isDark)
        : switch (widget.target.smartType) {
            SmartListType.today => palette.blue,
            SmartListType.scheduled => palette.red,
            SmartListType.all => palette.labelPrimary,
            SmartListType.flagged => palette.orange,
            SmartListType.urgent => const Color(0xFFEC6E96),
            SmartListType.groceries => palette.green,
            SmartListType.completed => palette.slate,
            null => palette.blue,
          };

    final fabColor = widget.target.smartType == SmartListType.all
        ? palette.blue
        : accentColor;

    var items = state.remindersForTarget(widget.target);
    final query = _searchCtrl.text.trim().toLowerCase();
    if (_showSearch && query.isNotEmpty) {
      items = items
          .where(
            (r) =>
                r.title.toLowerCase().contains(query) ||
                r.notes.toLowerCase().contains(query) ||
                r.tags.any((t) => t.toLowerCase().contains(query)),
          )
          .toList();
    }

    final isToday = widget.target.smartType == SmartListType.today;
    final isColumns =
        customList != null &&
        customList.viewMode == ListViewMode.columns &&
        sections.isNotEmpty &&
        !_showSearch;

    return CupertinoPageScaffold(
      backgroundColor: palette.groupedCanvas,
      resizeToAvoidBottomInset: true,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Floating Liquid Glass Bar (< back circle left | capsule right).
              Padding(
                padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 4),
                child: Row(
                  children: [
                    LiquidGlassCircleButton(
                      icon: CupertinoIcons.chevron_back,
                      iconSize: 22,
                      semanticLabel: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (_selectionMode)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: _exitSelection,
                        child: Text(
                          'Done',
                          style: AppleTypography.navTitle(palette.blue),
                        ),
                      )
                    else
                      LiquidGlassCapsule(
                        actions: [
                          if (widget.target.smartType == SmartListType.urgent &&
                              items.isNotEmpty)
                            LiquidGlassAction(
                              icon: CupertinoIcons.alarm_fill,
                              size: 19,
                              color: const Color(0xFFEC6E96),
                              onPressed: () => _openUrgentAlarm(items.first),
                            ),
                          LiquidGlassAction(
                            icon: CupertinoIcons.ellipsis,
                            size: 20,
                            onPressed: () => showRemindersMenuPopover(
                              context: context,
                              showCompleted:
                                  state.showCompletedFor(widget.target),
                              currentSort: state.sortOptionFor(widget.target),
                              isCustomList: customList != null,
                              canDeleteList:
                                  customList != null && !customList.isDefault,
                              viewModeLabel:
                                  customList != null && sections.isNotEmpty
                                      ? (customList.viewMode ==
                                              ListViewMode.columns
                                          ? 'View as List'
                                          : 'View as Columns')
                                      : null,
                              onToggleViewMode:
                                  customList != null && sections.isNotEmpty
                                      ? () => notifier
                                          .toggleListViewMode(customList.id)
                                      : null,
                              onToggleShowCompleted: () =>
                                  notifier.toggleShowCompleted(widget.target),
                              onSelectSort: (opt) =>
                                  notifier.setSortOption(widget.target, opt),
                              onSelectReminders: () =>
                                  setState(() => _selectionMode = true),
                              onShowListInfo: customList == null
                                  ? null
                                  : () => showListEditorSheet(
                                        context: context,
                                        existing: customList,
                                        onSave: ({
                                          required String name,
                                          required String colorKey,
                                          required String iconKey,
                                        }) =>
                                            notifier.updateList(
                                          customList.copyWith(
                                            name: name,
                                            colorKey: colorKey,
                                            iconKey: iconKey,
                                          ),
                                        ),
                                      ),
                              onDeleteList:
                                  customList == null || customList.isDefault
                                      ? null
                                      : () => _confirmDeleteList(
                                            customList.id,
                                            customList.name,
                                          ),
                            ),
                          ),
                          LiquidGlassAction(
                            icon: _showSearch
                                ? CupertinoIcons.xmark
                                : CupertinoIcons.search,
                            size: 19,
                            onPressed: () {
                              setState(() {
                                _showSearch = !_showSearch;
                                if (!_showSearch) _searchCtrl.clear();
                              });
                            },
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Large Accent-Tinted Title.
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppleTypography.largeTitle(accentColor),
                ),
              ),

              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: CupertinoSearchTextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    placeholder: 'Search in $title…',
                    borderRadius: BorderRadius.circular(14),
                    backgroundColor: palette.elevatedCard,
                    onChanged: (_) => setState(() {}),
                  ),
                ),

              // Body: Columns Board OR Today Time-Slots OR Sectioned List OR Flat List.
              Expanded(
                child: isColumns
                    ? _buildColumnsBoard(
                        context,
                        customList,
                        sections,
                        items,
                        state,
                        notifier,
                        palette,
                        accentColor,
                        bottomInset,
                      )
                    : CustomScrollView(
                        physics: AppleSprings.scrollPhysics,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          if (isToday && !_showSearch)
                            ..._buildTodayTimeSections(
                              context,
                              items,
                              state,
                              notifier,
                              palette,
                            )
                          else if (customList != null &&
                              sections.isNotEmpty &&
                              !_showSearch)
                            ..._buildCustomSections(
                              context,
                              customList,
                              sections,
                              items,
                              state,
                              notifier,
                              palette,
                              accentColor,
                            )
                          else ...[
                            if (items.isNotEmpty)
                              SliverList.builder(
                                itemCount: items.length,
                                itemBuilder: (context, idx) {
                                  final r = items[idx];
                                  final parent = widget.target.isCustom
                                      ? null
                                      : state.listById(r.listId);
                                  final rowColor = parent != null
                                      ? ApplePalette.swatchColor(
                                          parent.colorKey,
                                          palette.isDark,
                                        )
                                      : accentColor;
                                  return _buildRow(
                                    r,
                                    state,
                                    notifier,
                                    rowColor,
                                    parent?.name,
                                    showSep: idx < items.length - 1,
                                  );
                                },
                              ),
                            if (widget.target.smartType !=
                                SmartListType.completed)
                              SliverToBoxAdapter(
                                child: DottedAddRow(
                                  hint: items.isEmpty ? 'New Reminder' : null,
                                  onTap: () => notifier.startInlineReminder(
                                    target: widget.target,
                                  ),
                                ),
                              ),
                          ],
                          SliverToBoxAdapter(
                            child: SizedBox(height: bottomInset + 100),
                          ),
                        ],
                      ),
              ),
            ],
          ),

          // Undo glass pill.
          Positioned(
            left: 16,
            right: 84,
            bottom: bottomInset + 22,
            child: UndoGlassPill(
              visible: state.undo != null,
              message: state.undo?.message ?? '',
              onUndo: notifier.undoLastAction,
            ),
          ),

          // Floating circular Liquid Glass `+` button bottom-right!
          if (widget.target.smartType != SmartListType.completed)
            Positioned(
              right: 20,
              bottom: bottomInset > 0 ? bottomInset + 14 : 22,
              child: FloatingGlassAddButton(
                color: fabColor,
                onPressed: () => _openNewReminder(state, fabColor),
              ),
            ),
        ],
      ),
    );
  }

  /// Screenshot 1: Today grouped into Morning / Afternoon / Tonight + dotted rows!
  List<Widget> _buildTodayTimeSections(
    BuildContext context,
    List<ReminderItem> items,
    RemindersState state,
    RemindersNotifier notifier,
    ApplePalette palette,
  ) {
    final now = DateTime.now();
    final slotHours = {
      DayTimeSlot.morning: 9,
      DayTimeSlot.afternoon: 14,
      DayTimeSlot.tonight: 19,
    };

    final slivers = <Widget>[];
    for (final slot in DayTimeSlot.values) {
      final slotItems = items.where((r) => r.timeSlot == slot).toList();
      final dueTime = DateTime(
        now.year,
        now.month,
        now.day,
        slotHours[slot]!,
        0,
      );

      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            child: Text(
              slot.label,
              style: AppleTypography.subheadline(palette.labelSecondary)
                  .copyWith(fontWeight: FontWeight.w600, fontSize: 15.5),
            ),
          ),
        ),
      );

      if (slotItems.isNotEmpty) {
        slivers.add(
          SliverList.builder(
            itemCount: slotItems.length,
            itemBuilder: (context, idx) {
              final r = slotItems[idx];
              final parent = state.listById(r.listId);
              final rowColor = parent != null
                  ? ApplePalette.swatchColor(parent.colorKey, palette.isDark)
                  : palette.blue;
              return _buildRow(
                r,
                state,
                notifier,
                rowColor,
                parent?.name,
                showSep: false,
                forcedDue: dueTime,
                forcedHasTime: true,
              );
            },
          ),
        );
      }

      slivers.add(
        SliverToBoxAdapter(
          child: Column(
            children: [
              DottedAddRow(
                onTap: () => notifier.startInlineReminder(
                  target: widget.target,
                  forcedDueDate: dueTime,
                  forcedHasTime: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Container(
                  height: ApplePalette.hairline,
                  color: palette.separator.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return slivers;
  }

  /// Screenshot 3: Groceries & sectioned lists with bold collapsible headers + dotted rows!
  List<Widget> _buildCustomSections(
    BuildContext context,
    ReminderList list,
    List<ReminderSection> sections,
    List<ReminderItem> items,
    RemindersState state,
    RemindersNotifier notifier,
    ApplePalette palette,
    Color accentColor,
  ) {
    final slivers = <Widget>[];
    for (final sec in sections) {
      final secItems = items.where((r) => r.sectionId == sec.id).toList();
      slivers.add(
        SliverToBoxAdapter(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppleHaptics.selection();
              notifier.toggleSectionCollapsed(sec.id);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
              child: Row(
                children: [
                  Text(
                    sec.name,
                    style: AppleTypography.sectionTitle(palette.labelPrimary)
                        .copyWith(fontSize: 19),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: sec.isCollapsed ? -0.25 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: AppleSprings.smoothOut,
                    child: Icon(
                      CupertinoIcons.chevron_down,
                      size: 16,
                      color: palette.labelPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      if (!sec.isCollapsed) {
        if (secItems.isNotEmpty) {
          slivers.add(
            SliverList.builder(
              itemCount: secItems.length,
              itemBuilder: (context, idx) {
                final r = secItems[idx];
                return _buildRow(
                  r,
                  state,
                  notifier,
                  accentColor,
                  null,
                  showSep: false,
                  forcedSectionId: sec.id,
                );
              },
            ),
          );
        }
        slivers.add(
          SliverToBoxAdapter(
            child: DottedAddRow(
              onTap: () => notifier.startInlineReminder(
                target: widget.target,
                forcedSectionId: sec.id,
              ),
            ),
          ),
        );
      }

      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              height: ApplePalette.hairline,
              color: palette.separator.withValues(alpha: 0.65),
            ),
          ),
        ),
      );
    }

    // Any unsectioned items fall cleanly underneath.
    final orphan = items.where((r) => r.sectionId == null).toList();
    if (orphan.isNotEmpty) {
      slivers.add(
        SliverList.builder(
          itemCount: orphan.length,
          itemBuilder: (context, idx) => _buildRow(
            orphan[idx],
            state,
            notifier,
            accentColor,
            null,
            showSep: idx < orphan.length - 1,
          ),
        ),
      );
    }
    return slivers;
  }

  /// Screenshot 8: Horizontally scrollable Kanban Columns Board view!
  Widget _buildColumnsBoard(
    BuildContext context,
    ReminderList list,
    List<ReminderSection> sections,
    List<ReminderItem> items,
    RemindersState state,
    RemindersNotifier notifier,
    ApplePalette palette,
    Color accentColor,
    double bottomInset,
  ) {
    final colWidth = MediaQuery.sizeOf(context).width * 0.78;
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: AppleSprings.scrollPhysics,
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 96),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (context, idx) {
        final sec = sections[idx];
        final colItems = items.where((r) => r.sectionId == sec.id).toList();

        return SizedBox(
          width: colWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                child: Row(
                  children: [
                    Text(
                      sec.name,
                      style: AppleTypography.sectionTitle(palette.labelPrimary)
                          .copyWith(fontSize: 19),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _openNewReminder(
                        state,
                        accentColor,
                        sectionId: sec.id,
                      ),
                      child: Icon(
                        CupertinoIcons.add_circled,
                        size: 20,
                        color: palette.labelTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  physics: AppleSprings.scrollPhysics,
                  itemCount: colItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, rIdx) {
                    final r = colItems[rIdx];
                    return GestureDetector(
                      onTap: () => showReminderDetailsSheet(
                        context: context,
                        reminder: r,
                        lists: state.lists,
                        allExistingTags: state.allTags,
                        onSave: notifier.saveReminder,
                      ),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
                        decoration: BoxDecoration(
                          color: palette.elevatedCard,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF000000).withValues(
                                alpha: palette.isDark ? 0.45 : 0.045,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ReminderCheckbox(
                              checked: r.isCompleted,
                              accentColor: accentColor,
                              onChanged: () => notifier.toggleComplete(r.id),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      style: AppleTypography.body(
                                        r.isCompleted
                                            ? palette.labelSecondary
                                            : palette.labelPrimary,
                                      ).copyWith(
                                        decoration: r.isCompleted
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    if (r.dueDate != null ||
                                        r.repeatRule != RepeatRule.never) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        [
                                          if (r.dueDate != null)
                                            DateFormatters.dueBadge(
                                              r.dueDate!,
                                              hasTime: r.hasTime,
                                            ),
                                          if (r.repeatRule != RepeatRule.never)
                                            r.repeatRule.label,
                                        ].join(', '),
                                        style: AppleTypography.footnote(
                                          r.isOverdue
                                              ? palette.red
                                              : palette.labelSecondary,
                                        ),
                                      ),
                                    ],
                                    if (r.notes.trim().isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      Text(
                                        r.notes.trim(),
                                        style: AppleTypography.notes(
                                          palette.labelSecondary,
                                        ),
                                      ),
                                    ],
                                    if (r.tags.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          for (final t in r.tags)
                                            Text(
                                              '#$t',
                                              style: AppleTypography.footnote(
                                                palette.isDark
                                                    ? const Color(0xFF7CB8FF)
                                                    : const Color(0xFF4B7399),
                                              ).copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(
    ReminderItem r,
    RemindersState state,
    RemindersNotifier notifier,
    Color rowColor,
    String? listBadgeLabel, {
    required bool showSep,
    DateTime? forcedDue,
    bool forcedHasTime = false,
    String? forcedSectionId,
  }) {
    return ReminderRow(
      key: ValueKey('row_${r.id}'),
      reminder: r,
      accentColor: rowColor,
      listBadgeLabel: listBadgeLabel,
      listBadgeColor: rowColor,
      isEditing: state.editingReminderId == r.id,
      focusToken: state.focusToken,
      showSeparator: showSep,
      selectionMode: _selectionMode,
      isSelected: _selectedIds.contains(r.id),
      onToggleSelect: () {
        setState(() {
          if (_selectedIds.contains(r.id)) {
            _selectedIds.remove(r.id);
          } else {
            _selectedIds.add(r.id);
          }
        });
      },
      onToggleComplete: () => notifier.toggleComplete(r.id),
      onTitleChanged: (v) => notifier.updateTitleInline(r.id, v),
      onCommit: ({required bool createNextAfter}) => notifier.commitInline(
        r.id,
        target: widget.target,
        createNextAfter: createNextAfter,
        forcedDueDate: forcedDue,
        forcedHasTime: forcedHasTime,
        forcedSectionId: forcedSectionId,
      ),
      onRequestFocus: () => notifier.requestFocus(r.id),
      onToggleFlag: () => notifier.toggleFlag(r.id),
      onToggleSubtask: (subId) => notifier.toggleSubtask(r.id, subId),
      onDelete: () => notifier.deleteReminder(r.id),
      onOpenDetails: () => showReminderDetailsSheet(
        context: context,
        reminder: r,
        lists: state.lists,
        allExistingTags: state.allTags,
        onSave: notifier.saveReminder,
      ),
    );
  }
}
