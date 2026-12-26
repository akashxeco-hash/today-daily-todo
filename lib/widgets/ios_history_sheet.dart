import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/date_utils.dart';
import '../models/task_item.dart';
import '../state/daily_tasks_controller.dart';
import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';

/// Displays an authentic iOS modal sheet showing Yesterday's completed and
/// incomplete tasks (plus recent days), with subtle one-tap carry-over to Today.
Future<void> showIosHistorySheet({
  required BuildContext context,
  required DailyTasksController controller,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (context) => _IosHistorySheet(controller: controller),
  );
}

class _IosHistorySheet extends StatefulWidget {
  const _IosHistorySheet({required this.controller});

  final DailyTasksController controller;

  @override
  State<_IosHistorySheet> createState() => _IosHistorySheetState();
}

class _IosHistorySheetState extends State<_IosHistorySheet> {
  late String _selectedDateKey;
  List<TaskItem>? _archiveTasks;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedDateKey = widget.controller.yesterdayKey;
  }

  Future<void> _selectDate(String dateKey) async {
    if (_selectedDateKey == dateKey) return;
    IosHaptics.selection();
    setState(() {
      _selectedDateKey = dateKey;
      _isLoading = dateKey != widget.controller.yesterdayKey;
    });
    if (dateKey != widget.controller.yesterdayKey) {
      final loaded = await widget.controller.fetchTasksForDate(dateKey);
      if (mounted && _selectedDateKey == dateKey) {
        setState(() {
          _archiveTasks = loaded;
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _archiveTasks = null;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isYesterday = _selectedDateKey == widget.controller.yesterdayKey;
        final tasks = isYesterday
            ? widget.controller.yesterdayTasks
            : (_archiveTasks ?? const <TaskItem>[]);
        final incomplete = tasks.where((t) => !t.isCompleted).toList();
        final completed = tasks.where((t) => t.isCompleted).toList();
        final recentOthers = widget.controller.recentDateKeys
            .where((k) => k != widget.controller.yesterdayKey)
            .toList();
        final dateChips = [widget.controller.yesterdayKey, ...recentOthers];

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              constraints: BoxConstraints(maxHeight: maxHeight),
              decoration: BoxDecoration(
                color: palette.groupedBackground.withValues(alpha: 0.94),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 9),
                  // iOS sheet grabber handle.
                  Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: palette.sheetGrabber,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  // Sheet header row.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isYesterday
                                  ? 'Yesterday'
                                  : DateKeyUtils.shortDayAndDate(
                                      DateKeyUtils.parseKey(_selectedDateKey),
                                    ),
                              style: IosTypography.sheetTitle(
                                palette.labelPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isYesterday
                                  ? DateKeyUtils.fullDayAndDate(
                                      DateKeyUtils.parseKey(_selectedDateKey),
                                    )
                                  : '${completed.length} of ${tasks.length} completed',
                              style: IosTypography.footnote(
                                palette.labelSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'Done',
                            style: IosTypography.navTitle(palette.accent),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Date switcher pills when older days exist.
                  if (dateChips.length > 1)
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: IosSprings.scrollPhysics,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: dateChips.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final key = dateChips[index];
                          final selected = key == _selectedDateKey;
                          final label = index == 0
                              ? 'Yesterday'
                              : DateKeyUtils.shortDayAndDate(
                                  DateKeyUtils.parseKey(key),
                                );
                          return GestureDetector(
                            onTap: () => _selectDate(key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: IosSprings.smoothOut,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    selected ? palette.accent : palette.pillFill,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                label,
                                style: IosTypography.footnote(
                                  selected
                                      ? CupertinoColors.white
                                      : palette.labelPrimary,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Body content.
                  Flexible(
                    child: _isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(40),
                            child: CupertinoActivityIndicator(radius: 12),
                          )
                        : tasks.isEmpty
                            ? _EmptyArchiveState(
                                isYesterday: isYesterday,
                                palette: palette,
                              )
                            : SingleChildScrollView(
                                physics: IosSprings.scrollPhysics,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: IosPalette.horizontalMargin,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (incomplete.isNotEmpty) ...[
                                      _SectionLabel(
                                        title: 'UNFINISHED',
                                        count: incomplete.length,
                                        palette: palette,
                                      ),
                                      _ArchiveGroupCard(
                                        tasks: incomplete,
                                        palette: palette,
                                        onCarryOver: (task) async {
                                          IosHaptics.tapLight();
                                          await widget.controller
                                              .carryOverTaskToToday(task);
                                          if (!isYesterday && mounted) {
                                            setState(() {
                                              _archiveTasks = _archiveTasks
                                                  ?.where((t) => t.id != task.id)
                                                  .toList();
                                            });
                                          }
                                        },
                                      ),
                                      const SizedBox(height: 18),
                                    ],
                                    if (completed.isNotEmpty) ...[
                                      _SectionLabel(
                                        title: 'COMPLETED',
                                        count: completed.length,
                                        palette: palette,
                                      ),
                                      _ArchiveGroupCard(
                                        tasks: completed,
                                        palette: palette,
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                  ),

                  // Bottom primary action for Yesterday's unfinished items.
                  if (isYesterday && incomplete.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        bottomInset > 0 ? bottomInset + 8 : 18,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: CupertinoButton(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(14),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onPressed: () async {
                            IosHaptics.bumpMedium();
                            await widget.controller
                                .carryOverAllIncompleteFromYesterday();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: Text(
                            incomplete.length == 1
                                ? 'Move 1 Task to Today'
                                : 'Move ${incomplete.length} Tasks to Today',
                            style: IosTypography.navTitle(CupertinoColors.white),
                          ),
                        ),
                      ),
                    )
                  else
                    SizedBox(height: bottomInset > 0 ? bottomInset + 10 : 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.count,
    required this.palette,
  });

  final String title;
  final int count;
  final IosPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Row(
        children: [
          Text(title, style: IosTypography.sectionHeader(palette.labelSecondary)),
          const SizedBox(width: 6),
          Text(
            '· $count',
            style: IosTypography.sectionHeader(palette.labelTertiary).copyWith(
              fontFeatures: IosTypography.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveGroupCard extends StatelessWidget {
  const _ArchiveGroupCard({
    required this.tasks,
    required this.palette,
    this.onCarryOver,
  });

  final List<TaskItem> tasks;
  final IosPalette palette;
  final ValueChanged<TaskItem>? onCarryOver;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: ShapeBorderClipper(shape: IosPalette.squircle()),
      child: ColoredBox(
        color: palette.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < tasks.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      tasks[i].isCompleted
                          ? CupertinoIcons.check_mark_circled_solid
                          : CupertinoIcons.circle,
                      size: 21,
                      color: tasks[i].isCompleted
                          ? palette.accent.withValues(alpha: 0.72)
                          : palette.checkboxStroke,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tasks[i].title,
                        style: IosTypography.taskBody(
                          tasks[i].isCompleted
                              ? palette.labelSecondary
                              : palette.labelPrimary,
                        ).copyWith(
                          fontSize: 16,
                          decoration: tasks[i].isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                    if (onCarryOver != null)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        minimumSize: Size.zero,
                        color: palette.accent.withValues(
                          alpha: palette.isDark ? 0.2 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        onPressed: () => onCarryOver!(tasks[i]),
                        child: Text(
                          'Today',
                          style: IosTypography.footnote(palette.accent)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
              if (i < tasks.length - 1)
                Padding(
                  padding: const EdgeInsets.only(left: 47),
                  child: Container(
                    height: IosPalette.hairlineWidth,
                    color: palette.separator,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyArchiveState extends StatelessWidget {
  const _EmptyArchiveState({
    required this.isYesterday,
    required this.palette,
  });

  final bool isYesterday;
  final IosPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 38),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.checkmark_seal,
            size: 38,
            color: palette.labelTertiary,
          ),
          const SizedBox(height: 12),
          Text(
            isYesterday ? 'No tasks from yesterday' : 'Nothing recorded',
            style: IosTypography.navTitle(palette.labelPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Your previous daily lists are kept quietly here for review and carry-over.',
            textAlign: TextAlign.center,
            style: IosTypography.subheadline(palette.labelSecondary),
          ),
        ],
      ),
    );
  }
}
