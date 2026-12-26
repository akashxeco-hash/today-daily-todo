import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../providers/reminders_providers.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/frosted_chrome.dart';
import '../widgets/reminder_row.dart';
import '../widgets/reminders_popover_menu.dart';
import '../widgets/undo_glass_pill.dart';

class _TimelineSection {
  const _TimelineSection({
    required this.key,
    required this.title,
    required this.isOverdue,
    required this.sectionDate,
    required this.items,
  });

  final String key;
  final String title;
  final bool isOverdue;
  final DateTime sectionDate;
  final List<ReminderItem> items;
}

/// Chronological Apple Reminders Scheduled timeline grouping reminders into
/// Overdue (red), Today, Tomorrow, upcoming days of the week, and future months,
/// with inline `+` quick-add inside each section.
class ScheduledScreen extends ConsumerWidget {
  const ScheduledScreen({super.key});

  static const ListViewTarget _target =
      ListViewTarget.smart(SmartListType.scheduled);

  List<_TimelineSection> _buildSections(List<ReminderItem> items) {
    final now = DateTime.now();
    final today = DateFormatters.dateOnly(now);

    final overdue = <ReminderItem>[];
    final byDay = <DateTime, List<ReminderItem>>{};
    final byMonth = <String, List<ReminderItem>>{};
    final monthFirstDates = <String, DateTime>{};

    for (final r in items) {
      if (r.dueDate == null) continue;
      if (r.isOverdue) {
        overdue.add(r);
        continue;
      }
      final day = DateFormatters.dateOnly(r.dueDate!);
      final diff = day.difference(today).inDays;
      if (diff <= 7) {
        byDay.putIfAbsent(day, () => []).add(r);
      } else {
        final label = DateFormatters.monthSectionTitle(day);
        byMonth.putIfAbsent(label, () => []).add(r);
        monthFirstDates.putIfAbsent(label, () => day);
      }
    }

    final sections = <_TimelineSection>[];
    if (overdue.isNotEmpty) {
      sections.add(
        _TimelineSection(
          key: 'overdue',
          title: 'Overdue',
          isOverdue: true,
          sectionDate: today,
          items: overdue,
        ),
      );
    }

    final sortedDays = byDay.keys.toList()..sort();
    // Ensure Today & Tomorrow sections always remain ready for quick-add.
    if (!sortedDays.contains(today)) {
      byDay[today] = [];
      sortedDays.insert(0, today);
    }
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (!sortedDays.contains(tomorrow)) {
      byDay[tomorrow] = [];
      sortedDays.add(tomorrow);
      sortedDays.sort();
    }

    for (final day in sortedDays) {
      sections.add(
        _TimelineSection(
          key: 'day_${day.year}_${day.month}_${day.day}',
          title: DateFormatters.scheduledSectionTitle(day, now: now),
          isOverdue: false,
          sectionDate: day,
          items: byDay[day]!,
        ),
      );
    }

    final sortedMonths = byMonth.keys.toList()
      ..sort((a, b) => monthFirstDates[a]!.compareTo(monthFirstDates[b]!));
    for (final label in sortedMonths) {
      sections.add(
        _TimelineSection(
          key: 'month_$label',
          title: label,
          isOverdue: false,
          sectionDate: monthFirstDates[label]!,
          items: byMonth[label]!,
        ),
      );
    }

    return sections;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ApplePalette.of(context);
    final state = ref.watch(remindersProvider);
    final notifier = ref.read(remindersProvider.notifier);
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom > 0
        ? MediaQuery.viewInsetsOf(context).bottom
        : MediaQuery.viewPaddingOf(context).bottom;

    final items = state.remindersForTarget(_target);
    final sections = _buildSections(items);
    final showCompleted = state.showCompletedFor(_target);
    final sortOpt = state.sortOptionFor(_target);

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
                  title: 'Scheduled',
                  accentColor: palette.red,
                  palette: palette,
                  onBack: () => Navigator.of(context).pop(),
                  trailing: CupertinoButton(
                    padding: const EdgeInsets.all(6),
                    minimumSize: const Size.square(40),
                    onPressed: () => showRemindersMenuPopover(
                      context: context,
                      showCompleted: showCompleted,
                      currentSort: sortOpt,
                      isCustomList: false,
                      canDeleteList: false,
                      onToggleShowCompleted: () =>
                          notifier.toggleShowCompleted(_target),
                      onSelectSort: (opt) =>
                          notifier.setSortOption(_target, opt),
                      onSelectReminders: () {},
                    ),
                    child: Icon(
                      CupertinoIcons.ellipsis_circle,
                      size: 23,
                      color: palette.blue,
                    ),
                  ),
                ),
              ),
              for (final section in sections) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 12, 4),
                    child: Row(
                      children: [
                        Text(
                          section.title,
                          style: AppleTypography.sectionTitle(
                            section.isOverdue
                                ? palette.red
                                : palette.labelPrimary,
                          ).copyWith(fontSize: 19),
                        ),
                        const SizedBox(width: 8),
                        if (section.items.isNotEmpty)
                          Text(
                            '${section.items.length}',
                            style: AppleTypography.subheadline(
                              palette.labelSecondary,
                            ).copyWith(fontFeatures: AppleTypography.tabular),
                          ),
                        const Spacer(),
                        if (!section.isOverdue)
                          CupertinoButton(
                            padding: const EdgeInsets.all(4),
                            minimumSize: const Size.square(32),
                            onPressed: () {
                              AppleHaptics.light();
                              notifier.startInlineReminder(
                                target: _target,
                                forcedDueDate: section.sectionDate,
                              );
                            },
                            child: Icon(
                              CupertinoIcons.add_circled,
                              size: 20,
                              color: palette.labelSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    height: ApplePalette.hairline,
                    color: palette.separator,
                  ),
                ),
                if (section.items.isNotEmpty)
                  SliverList.builder(
                    itemCount: section.items.length,
                    itemBuilder: (context, idx) {
                      final r = section.items[idx];
                      final list = state.listById(r.listId);
                      final listColor = list != null
                          ? ApplePalette.swatchColor(
                              list.colorKey,
                              palette.isDark,
                            )
                          : palette.red;
                      return ReminderRow(
                        key: ValueKey('sched_${section.key}_${r.id}'),
                        reminder: r,
                        accentColor: listColor,
                        listBadgeLabel: list?.name,
                        listBadgeColor: listColor,
                        isEditing: state.editingReminderId == r.id,
                        focusToken: state.focusToken,
                        showSeparator: idx < section.items.length - 1,
                        onToggleComplete: () => notifier.toggleComplete(r.id),
                        onTitleChanged: (v) =>
                            notifier.updateTitleInline(r.id, v),
                        onCommit: ({required bool createNextAfter}) =>
                            notifier.commitInline(
                          r.id,
                          target: _target,
                          createNextAfter: createNextAfter,
                          forcedDueDate: section.sectionDate,
                        ),
                        onRequestFocus: () => notifier.requestFocus(r.id),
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
              ],
              SliverToBoxAdapter(
                child: SizedBox(height: bottomInset + 96),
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

          // Bottom frosted toolbar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FrostedBottomToolbar(
              leftLabel: 'New Reminder',
              leftColor: palette.red,
              onLeftTap: () => showReminderDetailsSheet(
                context: context,
                isNew: true,
                reminder: ReminderItem(
                  id: const Uuid().v4(),
                  listId: state.defaultList.id,
                  title: '',
                  dueDate: DateFormatters.dateOnly(DateTime.now()),
                  sortOrder: state.reminders.length,
                  createdAt: DateTime.now(),
                  notificationId: 0,
                ),
                lists: state.lists,
                allExistingTags: state.allTags,
                onSave: notifier.createReminder,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
