import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reminder_enums.dart';
import '../models/reminder_list.dart';
import '../providers/reminders_providers.dart';
import '../sheets/list_editor_sheet.dart';
import '../sheets/new_reminder_sheet.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/list_icon_badge.dart';
import '../widgets/reminder_row.dart';
import '../widgets/smart_list_card.dart';
import '../widgets/undo_glass_pill.dart';
import 'list_detail_screen.dart';
import 'scheduled_screen.dart';

/// Exact iOS 26 Liquid Glass Home Dashboard matching Screenshot 7:
/// - Floating top-right capsule `[Add List | ••• | Search]`
/// - 2-column vibrant gradient Smart List squircle cards (Today, Scheduled,
///   All, Flagged, Urgent, Groceries)
/// - Elevated rounded-24 My Lists card with collapsible Folder groups (Travel)
///   and "This list is shared" subtitles
/// - Tags pill wrap (`All Tags`, `#work`, `#home`, etc.)
/// - Floating circular blue `+` action button bottom-right
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showSearch = false;
  bool _editMode = false;
  final Set<String> _collapsedGroups = {};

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
    if (type == SmartListType.groceries) {
      final groc = ref.read(remindersProvider).groceriesList;
      if (groc != null) {
        Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) =>
                ListDetailScreen(target: ListViewTarget.custom(groc.id)),
          ),
        );
        return;
      }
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
        builder: (_) =>
            ListDetailScreen(target: ListViewTarget.custom(listId)),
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

  void _openAddList() {
    final notifier = ref.read(remindersProvider.notifier);
    showListEditorSheet(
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
    );
  }

  void _openNewReminder(RemindersState state) {
    final notifier = ref.read(remindersProvider.notifier);
    showNewReminderSheet(
      context: context,
      lists: state.lists,
      defaultListId: state.defaultList.id,
      onCreate: notifier.createReminder,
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

  void _showHomeMenu() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() => _editMode = !_editMode);
            },
            child: Text(_editMode ? 'Done Editing Lists' : 'Edit Lists'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openSmart(SmartListType.completed);
            },
            child: const Text('View Completed'),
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
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    if (!state.isLoaded) {
      return CupertinoPageScaffold(
        backgroundColor: palette.groupedCanvas,
        child: const Center(child: CupertinoActivityIndicator(radius: 13)),
      );
    }

    final searching = _showSearch && state.searchQuery.trim().isNotEmpty;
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
              // Floating top-right Liquid Glass capsule [Add List | ••• | Search].
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 12),
                  child: Row(
                    children: [
                      if (_editMode)
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          onPressed: () => setState(() => _editMode = false),
                          child: Text(
                            'Done',
                            style: AppleTypography.navTitle(palette.blue),
                          ),
                        ),
                      const Spacer(),
                      LiquidGlassCapsule(
                        actions: [
                          LiquidGlassAction(
                            icon: CupertinoIcons.text_badge_plus,
                            size: 20,
                            onPressed: _openAddList,
                          ),
                          LiquidGlassAction(
                            icon: CupertinoIcons.ellipsis,
                            size: 20,
                            onPressed: _showHomeMenu,
                          ),
                          LiquidGlassAction(
                            icon: _showSearch
                                ? CupertinoIcons.xmark
                                : CupertinoIcons.search,
                            size: 19,
                            onPressed: () {
                              setState(() {
                                _showSearch = !_showSearch;
                                if (!_showSearch) {
                                  _searchCtrl.clear();
                                  notifier.setSearchQuery('');
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Expandable frosted search field when Search icon is tapped.
              if (_showSearch)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: CupertinoSearchTextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      placeholder: 'Search titles, notes, #tags…',
                      borderRadius: BorderRadius.circular(16),
                      backgroundColor: palette.elevatedCard,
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
                      padding: const EdgeInsets.all(40),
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
                // EDIT MODE: Smart List toggles & reorder.
                if (_editMode)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: _ElevatedCard(
                        palette: palette,
                        child: Column(
                          children: [
                            for (var i = 0;
                                i < state.smartConfigs.length;
                                i++) ...[
                              _SmartEditRow(
                                type: state.smartConfigs[i].type,
                                isVisible: state.smartConfigs[i].isVisible,
                                palette: palette,
                                onToggle: () =>
                                    notifier.toggleSmartListVisibility(
                                  state.smartConfigs[i].type,
                                ),
                                onMoveUp: i > 0
                                    ? () =>
                                        notifier.reorderSmartLists(i, i - 1)
                                    : null,
                                onMoveDown: i < state.smartConfigs.length - 1
                                    ? () =>
                                        notifier.reorderSmartLists(i, i + 1)
                                    : null,
                              ),
                              if (i < state.smartConfigs.length - 1)
                                _sep(palette, left: 54),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  // 2-Column Vibrant Gradient Smart Lists Grid (Screenshot 7!).
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: _SmartGradientGrid(
                        configs: visibleSmarts,
                        state: state,
                        onTap: _openSmart,
                      ),
                    ),
                  ),

                // My Lists Section Header.
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 10),
                    child: Text(
                      'My Lists',
                      style: AppleTypography.sectionTitle(palette.labelPrimary),
                    ),
                  ),
                ),

                // Elevated Rounded-24 My Lists Card with Collapsible Groups!
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: _ElevatedCard(
                      palette: palette,
                      child: _buildGroupedListsBody(state, notifier, palette),
                    ),
                  ),
                ),

                // Tags Section matching Screenshot 7!
                if (tags.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 10),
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
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TagPill(
                            label: 'All Tags',
                            palette: palette,
                            onTap: () => _openSmart(SmartListType.all),
                          ),
                          for (final tag in tags)
                            _TagPill(
                              label: '#$tag',
                              palette: palette,
                              onTap: () => _openTag(tag),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],

              SliverToBoxAdapter(
                child: SizedBox(height: bottomInset + 104),
              ),
            ],
          ),

          // Undo frosted pill.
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

          // Floating Liquid Glass circular Blue `+` button bottom-right!
          Positioned(
            right: 20,
            bottom: bottomInset > 0 ? bottomInset + 14 : 22,
            child: FloatingGlassAddButton(
              color: palette.blue,
              onPressed: () => _openNewReminder(state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedListsBody(
    RemindersState state,
    RemindersNotifier notifier,
    ApplePalette palette,
  ) {
    final rows = <Widget>[];
    final renderedGroups = <String>{};

    // Keep Groceries visible under Smart Lists only, or let custom lists show cleanly.
    final displayLists =
        state.lists.where((l) => !l.isGroceries).toList();

    for (var i = 0; i < displayLists.length; i++) {
      final list = displayLists[i];
      final group = list.groupName;

      if (group != null && group.isNotEmpty) {
        if (renderedGroups.contains(group)) continue;
        renderedGroups.add(group);
        final members = displayLists.where((l) => l.groupName == group).toList();
        final collapsed = _collapsedGroups.contains(group);

        rows.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppleHaptics.selection();
              setState(() {
                if (collapsed) {
                  _collapsedGroups.remove(group);
                } else {
                  _collapsedGroups.add(group);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.folder,
                    size: 24,
                    color: palette.labelSecondary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      group,
                      style: AppleTypography.body(palette.labelPrimary)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  AnimatedRotation(
                    turns: collapsed ? -0.25 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: AppleSprings.smoothOut,
                    child: Icon(
                      CupertinoIcons.chevron_down,
                      size: 16,
                      color: palette.labelSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if (!collapsed) {
          for (final m in members) {
            rows.add(_sep(palette, left: 72));
            rows.add(
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _MyListRow(
                  list: m,
                  count: state.countForList(m.id),
                  editMode: _editMode,
                  palette: palette,
                  onTap: () => _openCustomList(m.id),
                  onEdit: () => showListEditorSheet(
                    context: context,
                    existing: m,
                    onSave: ({
                      required String name,
                      required String colorKey,
                      required String iconKey,
                    }) =>
                        notifier.updateList(
                      m.copyWith(
                        name: name,
                        colorKey: colorKey,
                        iconKey: iconKey,
                      ),
                    ),
                  ),
                  onDelete: m.isDefault ? null : () => _confirmDeleteCustomList(m),
                ),
              ),
            );
          }
        }
      } else {
        rows.add(
          _MyListRow(
            list: list,
            count: state.countForList(list.id),
            editMode: _editMode,
            palette: palette,
            onTap: () => _openCustomList(list.id),
            onEdit: () => showListEditorSheet(
              context: context,
              existing: list,
              onSave: ({
                required String name,
                required String colorKey,
                required String iconKey,
              }) =>
                  notifier.updateList(
                list.copyWith(
                  name: name,
                  colorKey: colorKey,
                  iconKey: iconKey,
                ),
              ),
            ),
            onDelete:
                list.isDefault ? null : () => _confirmDeleteCustomList(list),
          ),
        );
      }

      if (i < displayLists.length - 1) {
        rows.add(_sep(palette, left: 60));
      }
    }

    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _sep(ApplePalette palette, {double left = 56}) => Padding(
        padding: EdgeInsets.only(left: left),
        child: Container(
          height: ApplePalette.hairline,
          color: palette.separator.withValues(alpha: 0.55),
        ),
      );
}

class _ElevatedCard extends StatelessWidget {
  const _ElevatedCard({required this.palette, required this.child});
  final ApplePalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.elevatedCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000)
                .withValues(alpha: palette.isDark ? 0.45 : 0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final ApplePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppleHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: palette.elevatedCard,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF000000)
                  .withValues(alpha: palette.isDark ? 0.35 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: AppleTypography.subheadline(palette.labelPrimary)
              .copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _SmartGradientGrid extends StatelessWidget {
  const _SmartGradientGrid({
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
            const SizedBox(width: 12),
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
        rows.add(const SizedBox(height: 12));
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
  });

  final ReminderList list;
  final int count;
  final bool editMode;
  final ApplePalette palette;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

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
                    horizontal: 16,
                    vertical: 11.5,
                  ),
                  child: Row(
                    children: [
                      ListIconBadge.forCustom(
                        colorKey: widget.list.colorKey,
                        iconKey: widget.list.iconKey,
                        isDark: p.isDark,
                        size: 32,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.list.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppleTypography.body(p.labelPrimary),
                            ),
                            if (widget.list.isShared)
                              Text(
                                'This list is shared',
                                style: AppleTypography.footnote(
                                  p.labelSecondary,
                                ),
                              ),
                          ],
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
