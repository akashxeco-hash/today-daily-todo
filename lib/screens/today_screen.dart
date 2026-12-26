import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/task_item.dart';
import '../state/daily_tasks_controller.dart';
import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';
import '../widgets/ios_completed_section.dart';
import '../widgets/ios_frosted_header.dart';
import '../widgets/ios_history_sheet.dart';
import '../widgets/ios_new_task_row.dart';
import '../widgets/ios_settings_sheet.dart';
import '../widgets/ios_task_row.dart';
import '../widgets/ios_toast.dart';

/// Primary daily focus screen replicating native iOS Reminders polish,
/// spring physics, collapsible frosted header, elastic swipe-to-delete,
/// drag-and-drop reordering, and frictionless vertical task entry.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.controller,
  });

  final DailyTasksController controller;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      widget.controller.flushPendingEdits();
    } else if (state == AppLifecycleState.resumed) {
      widget.controller.checkForNewDay();
    }
  }

  void _handleEmptySpaceTap() {
    final ctrl = widget.controller;
    final editingId = ctrl.editingTaskId;
    if (editingId != null && ctrl.isDraft(editingId)) {
      ctrl.commitTask(editingId, createNextAfter: false);
      FocusScope.of(context).unfocus();
      return;
    }
    IosHaptics.tapLight();
    ctrl.startNewTask();
  }

  void _openYesterday() {
    FocusScope.of(context).unfocus();
    showIosHistorySheet(context: context, controller: widget.controller);
  }

  void _openSettings() {
    FocusScope.of(context).unfocus();
    showIosSettingsSheet(context: context, controller: widget.controller);
  }

  Widget _dragProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
    IosPalette palette,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = IosSprings.smoothOut.transform(animation.value);
        final scale = 1.0 + (0.026 * t);
        return Transform.scale(
          scale: scale,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: palette.elevatedSurface,
              shape: IosPalette.squircle(IosPalette.cardRadius),
              shadows: [
                BoxShadow(
                  color: palette.dragShadow.withValues(
                    alpha: palette.dragShadow.a * t,
                  ),
                  blurRadius: 26 * t,
                  spreadRadius: 1 * t,
                  offset: Offset(0, 12 * t),
                ),
              ],
            ),
            child: ClipPath(
              clipper: ShapeBorderClipper(
                shape: IosPalette.squircle(IosPalette.cardRadius),
              ),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    final media = MediaQuery.of(context);
    final topPadding = media.viewPadding.top;
    final bottomInset = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom
        : media.viewPadding.bottom;

    return CupertinoPageScaffold(
      backgroundColor: palette.groupedBackground,
      resizeToAvoidBottomInset: true,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final ctrl = widget.controller;

          if (!ctrl.isLoaded) {
            return const Center(child: CupertinoActivityIndicator(radius: 12));
          }

          final activeTasks = ctrl.activeTasks;
          final completedTasks = ctrl.completedTasks;
          final totalCount = ctrl.totalNonEmptyCount;
          final doneCount = ctrl.completedNonEmptyCount;
          final showYesterdayHint = totalCount == 0 &&
              activeTasks.isEmpty &&
              ctrl.yesterdayIncompleteCount > 0;

          return Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                physics: IosSprings.scrollPhysics,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  // Collapsible Large Title Header with Frosted Glass.
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: IosFrostedHeaderDelegate(
                      topPadding: topPadding,
                      eyebrowDate: ctrl.formattedEyebrowDate,
                      yesterdayIncompleteCount: ctrl.yesterdayIncompleteCount,
                      onTapYesterday: _openYesterday,
                      onTapSettings: _openSettings,
                      palette: palette,
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 10)),

                  // Main Reorderable Inset Grouped Card (active tasks).
                  if (activeTasks.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: IosPalette.horizontalMargin,
                      ),
                      sliver: SliverReorderableList(
                        itemCount: activeTasks.length,
                        onReorderStart: (_) {
                          FocusScope.of(context).unfocus();
                          IosHaptics.selection();
                        },
                        onReorderEnd: (_) => IosHaptics.bumpMedium(),
                        onReorderItem: ctrl.reorderActiveTasks,
                        proxyDecorator: (child, index, animation) =>
                            _dragProxyDecorator(
                          child,
                          index,
                          animation,
                          palette,
                        ),
                        itemBuilder: (context, index) {
                          final task = activeTasks[index];
                          final isFirst = index == 0;
                          final borderRadius = isFirst
                              ? const BorderRadius.vertical(
                                  top: Radius.circular(IosPalette.cardRadius),
                                )
                              : BorderRadius.zero;

                          return ReorderableDelayedDragStartListener(
                            key: ValueKey('active_${task.id}'),
                            index: index,
                            child: ClipPath(
                              clipper: ShapeBorderClipper(
                                shape: RoundedSuperellipseBorder(
                                  borderRadius: borderRadius,
                                ),
                              ),
                              child: IosTaskRow(
                                task: task,
                                isEditing: ctrl.editingTaskId == task.id,
                                focusRequestToken: ctrl.focusRequestToken,
                                showBottomSeparator:
                                    index < activeTasks.length - 1,
                                onToggleComplete: () =>
                                    ctrl.toggleCompleted(task.id),
                                onTextChanged: (val) =>
                                    ctrl.updateTaskTitle(task.id, val),
                                onCommit: ({required bool createNextAfter}) =>
                                    ctrl.commitTask(
                                  task.id,
                                  createNextAfter: createNextAfter,
                                ),
                                onRequestFocus: () => ctrl.focusTask(task.id),
                                onBackspaceEmpty: () =>
                                    ctrl.removeEmptyAndFocusPrevious(task.id),
                                onDelete: () => ctrl.deleteTask(task.id),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Inline "+ New Task" button fused cleanly to card bottom
                  // (or rendered as its own full squircle card when empty).
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IosPalette.horizontalMargin,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: ClipPath(
                        clipper: ShapeBorderClipper(
                          shape: RoundedSuperellipseBorder(
                            borderRadius: activeTasks.isEmpty
                                ? BorderRadius.circular(IosPalette.cardRadius)
                                : const BorderRadius.vertical(
                                    bottom: Radius.circular(
                                      IosPalette.cardRadius,
                                    ),
                                  ),
                          ),
                        ),
                        child: ColoredBox(
                          color: palette.surface,
                          child: IosNewTaskRow(
                            showTopSeparator: activeTasks.isNotEmpty,
                            onTap: ctrl.startNewTask,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Subtle quiet metadata footer or fresh-slate hint.
                  if (totalCount > 0)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                        child: Row(
                          children: [
                            Text(
                              '$doneCount of $totalCount done',
                              style: IosTypography.footnote(
                                palette.labelSecondary,
                              ).copyWith(
                                fontFeatures: IosTypography.tabularFigures,
                              ),
                            ),
                            if (activeTasks.length > 1) ...[
                              Text(
                                '  ·  Hold to reorder',
                                style: IosTypography.footnote(
                                  palette.labelTertiary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  else if (showYesterdayHint)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _openYesterday,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.arrow_uturn_right_circle_fill,
                                size: 15,
                                color: palette.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                ctrl.yesterdayIncompleteCount == 1
                                    ? '1 unfinished task from yesterday'
                                    : '${ctrl.yesterdayIncompleteCount} unfinished tasks from yesterday',
                                style: IosTypography.footnote(
                                  palette.accent,
                                ).copyWith(fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Collapsible Completed section.
                  SliverToBoxAdapter(
                    child: IosCompletedSection(
                      tasks: completedTasks,
                      isExpanded: ctrl.completedExpanded,
                      editingTaskId: ctrl.editingTaskId,
                      focusRequestToken: ctrl.focusRequestToken,
                      onToggleExpanded: ctrl.toggleCompletedExpanded,
                      onToggleComplete: ctrl.toggleCompleted,
                      onTextChanged: ctrl.updateTaskTitle,
                      onCommit: (id, {required bool createNextAfter}) =>
                          ctrl.commitTask(id, createNextAfter: createNextAfter),
                      onRequestFocus: ctrl.focusTask,
                      onBackspaceEmpty: ctrl.removeEmptyAndFocusPrevious,
                      onDelete: ctrl.deleteTask,
                    ),
                  ),

                  // Open canvas below the list: tapping anywhere immediately
                  // opens a new vertical task line & keyboard.
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _handleEmptySpaceTap,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: 28,
                          bottom: bottomInset + 84,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: activeTasks.isEmpty && completedTasks.isEmpty
                              ? Text(
                                  'Tap anywhere to start today’s list',
                                  style: IosTypography.footnote(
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

              // Frosted floating Undo delete pill (zero Material SnackBar).
              Positioned(
                left: 16,
                right: 16,
                bottom: bottomInset + 18,
                child: IosUndoToast(
                  visible: ctrl.lastDeletedTask != null,
                  message: _toastMessage(ctrl.lastDeletedTask),
                  onUndo: ctrl.undoLastDelete,
                  onDismiss: ctrl.dismissUndoToast,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _toastMessage(TaskItem? task) {
    if (task == null) return 'Task deleted';
    return 'Task deleted';
  }
}
