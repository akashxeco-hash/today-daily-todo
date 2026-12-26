import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../providers/reminders_providers.dart';
import '../sheets/list_editor_sheet.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/frosted_chrome.dart';
import '../widgets/list_icon_badge.dart';
import '../widgets/reminder_row.dart';
import '../widgets/smart_list_card.dart';
import '../widgets/undo_glass_pill.dart';
import 'list_detail_screen.dart';
import 'scheduled_screen.dart';

/// Complete 1:1 Apple Reminders Home Screen (Lists Dashboard):
/// - Frosted top bar with Edit mode toggle (toggle/reorder Smart Lists & My Lists)
/// - Real-time pill CupertinoSearchTextField across titles, notes, URLs & #tags
/// - 2-column squircle Smart Lists Grid (Today live day, Scheduled, All, Flagged, Completed)
/// - Inset Grouped "My Lists" section with swipe-to-edit/delete
/// - Dynamic "Tags" pill wrap
/// - Frosted Bottom Toolbar (`+ New Reminder` | `Add List`)
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _editMode = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSmart(SmartListType type) {
    if (_editMode) return;
    if (type == SmartListType.scheduled) {
      Navigator.of(context).push(
        CupertinoPageRoute<void>(builder: (_) => const ScheduledScreen()),
      );
      return;
    }
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ListDetailScreen(target: ListViewTarget.smart(type)),
      ),
    );
  }

  void _openCustomList(String listId) {
    if (_editMode) return;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ListDetailScreen(
          target: ListViewTarget.custom(listId),
        ),
      ),
    );
  }

  void _openTag(String tag) {
    if (_editMode) return;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ListDetailScreen(target: ListViewTarget.tag(tag)),
      ),
    );
  }

  void _confirmDeleteCustomList(ReminderList list) {
    final notifier = ref.read(remindersProvider.notifier);
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Delete "${list.name}"?'),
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
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.deleteList(list.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openQuickAdd(RemindersState state) {
    final notifier = ref.read(remindersProvider.notifier);
    final now = DateTime.now();
    showReminderDetailsSheet(
      context: context,
      isNew: true,
      reminder: ReminderItem(
        id: const Uuid().v4(),
        listId: state.defaultList.id,
        title: '',
        dueDate: DateTime(now.year, now.month, now.day),
        sortOrder: state.reminders.length,
        createdAt: now,
        notificationId: 0,
      ),
      lists: state.lists,
      allExistingTags: state.allTags,
      onSave: notifier.createReminder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final state = ref.watch(remindersProvider);
    final notifier = ref.read(remindersProvider.notifier);
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    if (!state.isLoaded) {
      return CupertinoPageScaffold(
        backgroundColor: palette.groupedCanvas,
        child: const Center(child: CupertinoActivityIndicator(radius: 13)),
      );
    }

    final searching = state.searchQuery.trim().isNotEmpty;
    final searchHits = state.searchResults;
    final visibleSmarts =
        state.smartConfigs.where((c) => c.isVisible).toList();
    final tags = state.allTags;

    return CupertinoPageScaffold(
      backgroundColor: palette.groupedCanvas,
      child: Stack(
        children: [
          CustomScrollView(
            physics: AppleSprings.scrollPhysics,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // Clean transparent top header with Edit / Done toggle.
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPadding + 4, 12, 4),
                  child: Row(
                    children: [
                      const Spacer(),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        onPressed: () {
                          AppleHaptics.selection();
                          setState(() => _editMode = !_editMode);
                        },
                        child: Text(
                          _editMode ? 'Done' : 'Edit',
                          style: _editMode
                              ? AppleTypography.navTitle(palette.blue)
                              : AppleTypography.body(palette.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Authentic pill-shaped iOS search bar.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                  child: CupertinoSearchTextField(
                    controller: _searchCtrl,
                    placeholder: 'Search',
                    borderRadius: BorderRadius.circular(11),
                    backgroundColor: palette.searchFill,
                    style: AppleTypography.body(palette.labelPrimary),
                    placeholderStyle:
                        AppleTypography.body(palette.labelSecondary),
                    onChanged: notifier.setSearchQuery,
                    onSuffixTap: () {
                      _searchCtrl.clear();
                      notifier.setSearchQuery('');
                    },
                  ),
                ),
              ),

              if (searching) ...[
                if (searchHits.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 48,
                      ),
                      child: Center(
                        child: Text(
                          'No Results',
                          style: AppleTypography.navTitle(
                            palette.labelSecondary,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: searchHits.length,
                    itemBuilder: (context, idx) {
                      final r = searchHits[idx];
                      final list = state.listById(r.listId);
                      final color = list != null
                          ? ApplePalette.swatchColor(
                              list.colorKey,
                              palette.isDark,
                            )
                          : palette.blue;
                      return ReminderRow(
                        key: ValueKey('search_${r.id}'),
                        reminder: r,
                        accentColor: color,
                        listBadgeLabel: list?.name,
                        listBadgeColor: color,
                        isEditing: false,
                        focusToken: 0,
                        showSeparator: idx < searchHits.length - 1,
                        onToggleComplete: () => notifier.toggleComplete(r.id),
                        onTitleChanged: (v) =>
                            notifier.updateTitleInline(r.id, v),
                        onCommit: ({required bool createNextAfter}) =>
                            notifier.commitInline(
                          r.id,
                          target: ListViewTarget.custom(r.listId),
                        ),
                        onRequestFocus: () {},
                        onToggleFlag: () => notifier.toggleFlag(r.id),
                        onToggleSubtask: (subId) =>
                            notifier.toggleSubtask(r.id, subId),
                        onDelete: () => notifier.deleteReminder(r.id),
                        onOpenDetails: () => showReminderDetailsSheet(
                          context: context,
                          reminder: r,
                          lists: state.lists,
                          allExistingTags: state.allTags,
                          onSave: notifier.saveReminder,
                        ),
                      );
                    },
                  ),
              ] else ...[
                // EDIT MODE: Smart List toggle & reorder card.
                if (_editMode)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: ClipPath(
                        clipper:
                            ShapeBorderClipper(shape: ApplePalette.squircle()),
                        child: ColoredBox(
                          color: palette.elevatedCard,
                          child: Column(
                            children: [
                              for (var i = 0;
                                  i < state.smartConfigs.length;
                                  i++) ...[
                                _SmartEditRow(
                                  type: state.smartConfigs[i].type,
                                  isVisible: state.smartConfigs[i].isVisible,
                                  palette: palette,
                                  onToggle: () {
                                    AppleHaptics.light();
                                    notifier.toggleSmartListVisibility(
                                      state.smartConfigs[i].type,
                                    );
                                  },
                                  onMoveUp: i > 0
                                      ? () {
                                          AppleHaptics.selection();
                                          notifier.reorderSmartLists(i, i - 1);
                                        }
                                      : null,
                                  onMoveDown: i < state.smartConfigs.length - 1
                                      ? () {
                                          AppleHaptics.selection();
                                          notifier.reorderSmartLists(i, i + 1);
                                        }
                                      : null,
                                ),
                                if (i < state.smartConfigs.length - 1)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 54),
                                    child: Container(
                                      height: ApplePalette.hairline,
                                      color: palette.separator,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  // 2-Column Smart Lists Grid.
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: _SmartGrid(
                        configs: visibleSmarts,
                        state: state,
                        onTap: _openSmart,
                      ),
                    ),
                  ),

                // My Lists Section Header.
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 8),
                    child: Text(
                      'My Lists',
                      style: AppleTypography.sectionTitle(palette.labelPrimary),
                    ),
                  ),
                ),

                // Inset Grouped My Lists card.
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: ClipPath(
                      clipper:
                          ShapeBorderClipper(shape: ApplePalette.squircle()),
                      child: ColoredBox(
                        color: palette.elevatedCard,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < state.lists.length; i++) ...[
                              _MyListRow(
                                list: state.lists[i],
                                count: state.countForList(state.lists[i].id),
                                editMode: _editMode,
                                palette: palette,
                                onTap: () => _openCustomList(state.lists[i].id),
                                onEdit: () => showListEditorSheet(
                                  context: context,
                                  existing: state.lists[i],
                                  onSave: ({
                                    required String name,
                                    required String colorKey,
                                    required String iconKey,
                                  }) =>
                                      notifier.updateList(
                                    state.lists[i].copyWith(
                                      name: name,
                                      colorKey: colorKey,
                                      iconKey: iconKey,
                                    ),
                                  ),
                                ),
                                onDelete: state.lists[i].isDefault
                                    ? null
                                    : () => _confirmDeleteCustomList(
                                          state.lists[i],
                                        ),
                                onMoveUp: _editMode && i > 0
                                    ? () {
                                        AppleHaptics.selection();
                                        notifier.reorderLists(i, i - 1);
                                      }
                                    : null,
                                onMoveDown:
                                    _editMode && i < state.lists.length - 1
                                        ? () {
                                            AppleHaptics.selection();
                                            notifier.reorderLists(i, i + 1);
                                          }
                                        : null,
                              ),
                              if (i < state.lists.length - 1)
                                Padding(
                                  padding: const EdgeInsets.only(left: 56),
                                  child: Container(
                                    height: ApplePalette.hairline,
                                    color: palette.separator,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Dynamic Tags Section (appears automatically whenever tags exist).
                if (tags.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 8),
                      child: Text(
                        'Tags',
                        style:
                            AppleTypography.sectionTitle(palette.labelPrimary),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: ShapeDecoration(
                          color: palette.elevatedCard,
                          shape: ApplePalette.squircle(),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in tags)
                              GestureDetector(
                                onTap: () {
                                  AppleHaptics.selection();
                                  _openTag(tag);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.pillFill,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    '#$tag',
                                    style: AppleTypography.subheadline(
                                      palette.labelPrimary,
                                    ).copyWith(fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],

              SliverToBoxAdapter(
                child: SizedBox(height: bottomInset + 92),
              ),
            ],
          ),

          // Undo glass pill.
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

          // Frosted Bottom Toolbar: `+ New Reminder` | `Add List`.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FrostedBottomToolbar(
              leftLabel: 'New Reminder',
              rightLabel: 'Add List',
              onLeftTap: () => _openQuickAdd(state),
              onRightTap: () => showListEditorSheet(
                context: context,
                onSave: ({
                  required String name,
                  required String colorKey,
                  required String iconKey,
                }) async {
                  await notifier.createList(
                    name: name,
                    colorKey: colorKey,
                    iconKey: iconKey,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartGrid extends StatelessWidget {
  const _SmartGrid({
    required this.configs,
    required this.state,
    required this.onTap,
  });

  final List<dynamic> configs;
  final RemindersState state;
  final ValueChanged<SmartListType> onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < configs.length; i += 2) {
      final first = configs[i].type as SmartListType;
      final hasSecond = i + 1 < configs.length;
      final second = hasSecond ? configs[i + 1].type as SmartListType : null;

      rows.add(
        Row(
          children: [
            Expanded(
              child: SmartListCard(
                type: first,
                count: state.countForSmart(first),
                onTap: () => onTap(first),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: second != null
                  ? SmartListCard(
                      type: second,
                      count: state.countForSmart(second),
                      onTap: () => onTap(second),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < configs.length) {
        rows.add(const SizedBox(height: 14));
      }
    }
    return Column(children: rows);
  }
}

class _SmartEditRow extends StatelessWidget {
  const _SmartEditRow({
    required this.type,
    required this.isVisible,
    required this.palette,
    required this.onToggle,
    this.onMoveUp,
    this.onMoveDown,
  });

  final SmartListType type;
  final bool isVisible;
  final ApplePalette palette;
  final VoidCallback onToggle;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: Icon(
              isVisible
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: 24,
              color: isVisible ? palette.blue : palette.checkboxRing,
            ),
          ),
          const SizedBox(width: 12),
          ListIconBadge.forSmart(type: type, palette: palette, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              type.title,
              style: AppleTypography.body(palette.labelPrimary),
            ),
          ),
          if (onMoveUp != null)
            CupertinoButton(
              padding: const EdgeInsets.all(4),
              minimumSize: const Size.square(28),
              onPressed: onMoveUp,
              child: Icon(
                CupertinoIcons.chevron_up,
                size: 16,
                color: palette.labelSecondary,
              ),
            ),
          if (onMoveDown != null)
            CupertinoButton(
              padding: const EdgeInsets.all(4),
              minimumSize: const Size.square(28),
              onPressed: onMoveDown,
              child: Icon(
                CupertinoIcons.chevron_down,
                size: 16,
                color: palette.labelSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _MyListRow extends StatefulWidget {
  const _MyListRow({
    required this.list,
    required this.count,
    required this.editMode,
    required this.palette,
    required this.onTap,
    required this.onEdit,
    this.onDelete,
    this.onMoveUp,
    this.onMoveDown,
  });

  final ReminderList list;
  final int count;
  final bool editMode;
  final ApplePalette palette;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  State<_MyListRow> createState() => _MyListRowState();
}

class _MyListRowState extends State<_MyListRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swipeCtrl;

  @override
  void initState() {
    super.initState();
    _swipeCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void dispose() {
    _swipeCtrl.dispose();
    super.dispose();
  }

  double get _maxSwipe => widget.onDelete != null ? 132.0 : 66.0;

  void _snap(double target) {
    _swipeCtrl.animateWith(
      SpringSimulation(AppleSprings.interactive, _swipeCtrl.value, target, 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return ClipRect(
      child: Stack(
        children: [
          if (!widget.editMode)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _swipeCtrl,
                builder: (context, _) {
                  if (_swipeCtrl.value >= 0) return const SizedBox.shrink();
                  final reveal = (-_swipeCtrl.value).clamp(0.0, 220.0);
                  final count = widget.onDelete != null ? 2 : 1;
                  final each = reveal / count;
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () {
                            _snap(0);
                            widget.onEdit();
                          },
                          child: Container(
                            width: each,
                            color: p.slate,
                            alignment: Alignment.center,
                            child: const Icon(
                              CupertinoIcons.info,
                              color: CupertinoColors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        if (widget.onDelete != null)
                          GestureDetector(
                            onTap: () {
                              _snap(0);
                              widget.onDelete!();
                            },
                            child: Container(
                              width: each,
                              color: p.red,
                              alignment: Alignment.center,
                              child: const Icon(
                                CupertinoIcons.trash_fill,
                                color: CupertinoColors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          AnimatedBuilder(
            animation: _swipeCtrl,
            builder: (context, child) => Transform.translate(
              offset: Offset(_swipeCtrl.value, 0),
              child: child,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: widget.editMode
                  ? null
                  : (d) {
                      final next = (_swipeCtrl.value + d.delta.dx)
                          .clamp(-_maxSwipe * 1.25, 0.0);
                      _swipeCtrl.value = next;
                    },
              onHorizontalDragEnd: widget.editMode
                  ? null
                  : (d) {
                      if (_swipeCtrl.value < -_maxSwipe * 0.4) {
                        _snap(-_maxSwipe);
                      } else {
                        _snap(0);
                      }
                    },
              onTap: () {
                if (_swipeCtrl.value < -10) {
                  _snap(0);
                  return;
                }
                AppleHaptics.selection();
                widget.onTap();
              },
              child: ColoredBox(
                color: p.elevatedCard,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10.5,
                  ),
                  child: Row(
                    children: [
                      ListIconBadge.forCustom(
                        colorKey: widget.list.colorKey,
                        iconKey: widget.list.iconKey,
                        isDark: p.isDark,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.list.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppleTypography.body(p.labelPrimary),
                        ),
                      ),
                      if (widget.editMode) ...[
                        CupertinoButton(
                          padding: const EdgeInsets.all(4),
                          minimumSize: const Size.square(28),
                          onPressed: widget.onEdit,
                          child: Icon(
                            CupertinoIcons.info_circle,
                            size: 20,
                            color: p.blue,
                          ),
                        ),
                        if (widget.onMoveUp != null)
                          CupertinoButton(
                            padding: const EdgeInsets.all(2),
                            minimumSize: const Size.square(26),
                            onPressed: widget.onMoveUp,
                            child: Icon(
                              CupertinoIcons.chevron_up,
                              size: 16,
                              color: p.labelSecondary,
                            ),
                          ),
                        if (widget.onMoveDown != null)
                          CupertinoButton(
                            padding: const EdgeInsets.all(2),
                            minimumSize: const Size.square(26),
                            onPressed: widget.onMoveDown,
                            child: Icon(
                              CupertinoIcons.chevron_down,
                              size: 16,
                              color: p.labelSecondary,
                            ),
                          ),
                        if (widget.onDelete != null)
                          CupertinoButton(
                            padding: const EdgeInsets.all(4),
                            minimumSize: const Size.square(28),
                            onPressed: widget.onDelete,
                            child: Icon(
                              CupertinoIcons.minus_circle_fill,
                              size: 20,
                              color: p.red,
                            ),
                          ),
                      ] else ...[
                        Text(
                          '${widget.count}',
                          style: AppleTypography.body(p.labelSecondary)
                              .copyWith(fontFeatures: AppleTypography.tabular),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 16,
                          color: p.labelTertiary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
