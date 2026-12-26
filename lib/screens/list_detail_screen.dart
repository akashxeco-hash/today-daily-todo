import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../providers/reminders_providers.dart';
import '../sheets/list_editor_sheet.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/frosted_chrome.dart';
import '../widgets/reminder_row.dart';
import '../widgets/reminders_popover_menu.dart';
import '../widgets/undo_glass_pill.dart';

/// Unified Apple Reminders List Detail screen backing Today, All, Flagged,
/// Completed, Tag filters, and Custom Lists.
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
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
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

  Future<void> _showMoveBatchSheet(RemindersState state) async {
    final notifier = ref.read(remindersProvider.notifier);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text('Move ${_selectedIds.length} Reminders'),
        actions: [
          for (final l in state.lists)
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await notifier.batchMoveToList(_selectedIds, l.id);
                _exitSelection();
              },
              child: Text(l.name),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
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
            SmartListType.completed => palette.slate,
            null => palette.blue,
          };

    final subtitle = widget.target.smartType == SmartListType.today
        ? DateFormatters.fullDayDate(DateTime.now())
        : null;

    final items = state.remindersForTarget(widget.target);
    final showCompleted = state.showCompletedFor(widget.target);
    final sortOpt = state.sortOptionFor(widget.target);
    final canReorder = sortOpt == SortOption.manual &&
        !_selectionMode &&
        widget.target.smartType != SmartListType.completed;
    final countLabel = widget.target.smartType == SmartListType.completed
        ? '${items.length}'
        : '${items.where((r) => !r.isCompleted && !state.draftIds.contains(r.id)).length}';

    return CupertinoPageScaffold(
      backgroundColor: palette.groupedCanvas,
      resizeToAvoidBottomInset: true,
      child: Stack(
        children: [
          CustomScrollView(
            physics: AppleSprings.scrollPhysics,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: CollapsibleRemindersHeader(
                  topPadding: topPadding,
                  title: title,
                  subtitle: subtitle,
                  countText: countLabel,
                  accentColor: accentColor,
                  palette: palette,
                  onBack: () => Navigator.of(context).pop(),
                  trailing: _selectionMode
                      ? CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          onPressed: _exitSelection,
                          child: Text(
                            'Done',
                            style: AppleTypography.navTitle(palette.blue),
                          ),
                        )
                      : CupertinoButton(
                          padding: const EdgeInsets.all(6),
                          minimumSize: const Size.square(40),
                          onPressed: () => showRemindersMenuPopover(
                            context: context,
                            showCompleted: showCompleted,
                            currentSort: sortOpt,
                            isCustomList: customList != null,
                            canDeleteList:
                                customList != null && !customList.isDefault,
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
                          child: Icon(
                            CupertinoIcons.ellipsis_circle,
                            size: 23,
                            color: palette.blue,
                          ),
                        ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 4)),

              // Main reorderable reminders list.
              if (items.isNotEmpty)
                canReorder
                    ? SliverReorderableList(
                        itemCount: items.length,
                        onReorderStart: (_) {
                          FocusScope.of(context).unfocus();
                          AppleHaptics.medium();
                        },
                        onReorderItem: (oldIdx, newIdx) => notifier
                            .reorderRemindersInView(items, oldIdx, newIdx),
                        proxyDecorator: (child, index, animation) {
                          return AnimatedBuilder(
                            animation: animation,
                            builder: (context, c) {
                              final t = AppleSprings.smoothOut
                                  .transform(animation.value);
                              return Transform.scale(
                                scale: 1.0 + 0.025 * t,
                                child: DecoratedBox(
                                  decoration: ShapeDecoration(
                                    color: palette.secondaryElevated,
                                    shape: ApplePalette.squircle(12),
                                    shadows: [
                                      BoxShadow(
                                        color: palette.dragShadow.withValues(
                                          alpha: palette.dragShadow.a * t,
                                        ),
                                        blurRadius: 24 * t,
                                        offset: Offset(0, 10 * t),
                                      ),
                                    ],
                                  ),
                                  child: c,
                                ),
                              );
                            },
                            child: child,
                          );
                        },
                        itemBuilder: (context, idx) {
                          final r = items[idx];
                          final rowColor = _rowAccent(
                            r,
                            state,
                            palette,
                            accentColor,
                          );
                          return ReorderableDelayedDragStartListener(
                            key: ValueKey('detail_${r.id}'),
                            index: idx,
                            child: _buildRow(
                              context,
                              r,
                              state,
                              notifier,
                              rowColor,
                              palette,
                              showSep: true,
                            ),
                          );
                        },
                      )
                    : SliverList.builder(
                        itemCount: items.length,
                        itemBuilder: (context, idx) {
                          final r = items[idx];
                          final rowColor = _rowAccent(
                            r,
                            state,
                            palette,
                            accentColor,
                          );
                          return _buildRow(
                            context,
                            r,
                            state,
                            notifier,
                            rowColor,
                            palette,
                            showSep: true,
                          );
                        },
                      ),

              // Open tap-anywhere space below the last reminder (spawns inline row!).
              SliverFillRemaining(
                hasScrollBody: false,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_selectionMode ||
                        widget.target.smartType == SmartListType.completed) {
                      return;
                    }
                    final editing = state.editingReminderId;
                    if (editing != null && state.draftIds.contains(editing)) {
                      notifier.commitInline(editing, target: widget.target);
                      FocusScope.of(context).unfocus();
                      return;
                    }
                    AppleHaptics.light();
                    notifier.startInlineReminder(target: widget.target);
                  },
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 28,
                      bottom: bottomInset + 84,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: items.isEmpty
                          ? Text(
                              widget.target.smartType == SmartListType.completed
                                  ? 'No Completed Reminders'
                                  : 'Tap to add a reminder',
                              style: AppleTypography.subheadline(
                                palette.labelTertiary,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Frosted Undo glass pill.
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomInset + 64,
            child: UndoGlassPill(
              visible: state.undo != null,
              message: state.undo?.message ?? '',
              onUndo: notifier.undoLastAction,
            ),
          ),

          // Bottom frosted toolbar (switches to batch action bar during Select mode!).
          if (widget.target.smartType != SmartListType.completed)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _selectionMode
                  ? FrostedBottomToolbar(
                      leftLabel: '',
                      onLeftTap: () {},
                      customContent: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _BatchIconAction(
                            icon: CupertinoIcons.flag_fill,
                            label: 'Flag',
                            color: _selectedIds.isEmpty
                                ? palette.labelTertiary
                                : palette.orange,
                            onTap: _selectedIds.isEmpty
                                ? null
                                : () async {
                                    await notifier.batchFlag(
                                      _selectedIds,
                                      true,
                                    );
                                    _exitSelection();
                                  },
                          ),
                          _BatchIconAction(
                            icon: CupertinoIcons.folder,
                            label: 'Move',
                            color: _selectedIds.isEmpty
                                ? palette.labelTertiary
                                : palette.blue,
                            onTap: _selectedIds.isEmpty
                                ? null
                                : () => _showMoveBatchSheet(state),
                          ),
                          _BatchIconAction(
                            icon: CupertinoIcons.checkmark_circle_fill,
                            label: 'Complete',
                            color: _selectedIds.isEmpty
                                ? palette.labelTertiary
                                : palette.green,
                            onTap: _selectedIds.isEmpty
                                ? null
                                : () async {
                                    await notifier.batchComplete(_selectedIds);
                                    _exitSelection();
                                  },
                          ),
                          _BatchIconAction(
                            icon: CupertinoIcons.trash_fill,
                            label: 'Delete',
                            color: _selectedIds.isEmpty
                                ? palette.labelTertiary
                                : palette.red,
                            onTap: _selectedIds.isEmpty
                                ? null
                                : () async {
                                    await notifier.batchDelete(_selectedIds);
                                    _exitSelection();
                                  },
                          ),
                        ],
                      ),
                    )
                  : FrostedBottomToolbar(
                      leftLabel: 'New Reminder',
                      leftColor: widget.target.smartType == SmartListType.all
                          ? palette.blue
                          : accentColor,
                      onLeftTap: () => notifier.startInlineReminder(
                        target: widget.target,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Color _rowAccent(
    ReminderItem r,
    RemindersState state,
    ApplePalette palette,
    Color fallback,
  ) {
    if (widget.target.isCustom) return fallback;
    final parentList = state.listById(r.listId);
    if (parentList == null) return fallback;
    return ApplePalette.swatchColor(parentList.colorKey, palette.isDark);
  }

  Widget _buildRow(
    BuildContext context,
    ReminderItem r,
    RemindersState state,
    RemindersNotifier notifier,
    Color rowColor,
    ApplePalette palette, {
    required bool showSep,
  }) {
    final parentList =
        widget.target.isCustom ? null : state.listById(r.listId);

    return ReminderRow(
      key: ValueKey('row_${r.id}'),
      reminder: r,
      accentColor: rowColor,
      listBadgeLabel: parentList?.name,
      listBadgeColor: parentList != null
          ? ApplePalette.swatchColor(parentList.colorKey, palette.isDark)
          : null,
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

class _BatchIconAction extends StatelessWidget {
  const _BatchIconAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null
          ? null
          : () {
              AppleHaptics.light();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: color),
            const SizedBox(height: 2),
            Text(label, style: AppleTypography.caption(color)),
          ],
        ),
      ),
    );
  }
}
