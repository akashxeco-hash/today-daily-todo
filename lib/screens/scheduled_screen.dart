import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../providers/reminders_providers.dart';
import '../sheets/new_reminder_sheet.dart';
import '../sheets/reminder_details_sheet.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/liquid_glass.dart';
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

/// Chronological iOS 26 Scheduled timeline with floating Liquid Glass chrome,
/// red coral accent, dotted inline add rows, and floating red `+` button.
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

    return CupertinoPageScaffold(
      backgroundColor: palette.groupedCanvas,
      resizeToAvoidBottomInset: true,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    LiquidGlassCapsule(
                      actions: [
                        LiquidGlassAction(
                          icon: CupertinoIcons.ellipsis,
                          size: 20,
                          onPressed: () => showRemindersMenuPopover(
                            context: context,
                            showCompleted: state.showCompletedFor(_target),
                            currentSort: state.sortOptionFor(_target),
                            isCustomList: false,
                            canDeleteList: false,
                            onToggleShowCompleted: () =>
                                notifier.toggleShowCompleted(_target),
                            onSelectSort: (opt) =>
                                notifier.setSortOption(_target, opt),
                            onSelectReminders: () {},
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                child: Text(
                  'Scheduled',
                  style: AppleTypography.largeTitle(palette.red),
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  physics: AppleSprings.scrollPhysics,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    for (final section in sections) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                          child: Text(
                            section.title,
                            style: AppleTypography.sectionTitle(
                              section.isOverdue
                                  ? palette.red
                                  : palette.labelPrimary,
                            ).copyWith(fontSize: 18),
                          ),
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
                              showSeparator: false,
                              onToggleComplete: () =>
                                  notifier.toggleComplete(r.id),
                              onTitleChanged: (v) =>
                                  notifier.updateTitleInline(r.id, v),
                              onCommit: ({required bool createNextAfter}) =>
                                  notifier.commitInline(
                                r.id,
                                target: _target,
                                createNextAfter: createNextAfter,
                                forcedDueDate: section.sectionDate,
                              ),
                              onRequestFocus: () =>
                                  notifier.requestFocus(r.id),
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
                      if (!section.isOverdue)
                        SliverToBoxAdapter(
                          child: DottedAddRow(
                            onTap: () => notifier.startInlineReminder(
                              target: _target,
                              forcedDueDate: section.sectionDate,
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Container(
                            height: ApplePalette.hairline,
                            color: palette.separator.withValues(alpha: 0.65),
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

          Positioned(
            right: 20,
            bottom: bottomInset > 0 ? bottomInset + 14 : 22,
            child: FloatingGlassAddButton(
              color: palette.red,
              onPressed: () => showNewReminderSheet(
                context: context,
                lists: state.lists,
                defaultListId: state.defaultList.id,
                initialDueDate: DateFormatters.dateOnly(DateTime.now()),
                onCreate: notifier.createReminder,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
