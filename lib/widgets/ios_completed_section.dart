import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/task_item.dart';
import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';
import 'ios_task_row.dart';

/// Collapsible iOS grouped section housing today's completed tasks with spring
/// chevron rotation and smooth expand/collapse animation.
class IosCompletedSection extends StatelessWidget {
  const IosCompletedSection({
    super.key,
    required this.tasks,
    required this.isExpanded,
    required this.editingTaskId,
    required this.focusRequestToken,
    required this.onToggleExpanded,
    required this.onToggleComplete,
    required this.onTextChanged,
    required this.onCommit,
    required this.onRequestFocus,
    required this.onBackspaceEmpty,
    required this.onDelete,
  });

  final List<TaskItem> tasks;
  final bool isExpanded;
  final String? editingTaskId;
  final int focusRequestToken;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onToggleComplete;
  final void Function(String id, String text) onTextChanged;
  final void Function(String id, {required bool createNextAfter}) onCommit;
  final ValueChanged<String> onRequestFocus;
  final ValueChanged<String> onBackspaceEmpty;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final palette = IosPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: IosPalette.horizontalMargin,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 22),
          // Collapsible header bar.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              IosHaptics.selection();
              onToggleExpanded();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: isExpanded ? 0.25 : 0.0,
                    duration: const Duration(milliseconds: 280),
                    curve: IosSprings.subtleBounce,
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 13,
                      color: palette.labelSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'COMPLETED',
                    style: IosTypography.sectionHeader(palette.labelSecondary),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.pillFill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${tasks.length}',
                      style: IosTypography.footnote(palette.labelSecondary)
                          .copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        fontFeatures: IosTypography.tabularFigures,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    isExpanded ? 'Hide' : 'Show',
                    style: IosTypography.footnote(palette.accent).copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Collapsible squircle card.
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: IosSprings.smoothOut,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClipPath(
                      clipper: ShapeBorderClipper(
                        shape: IosPalette.squircle(),
                      ),
                      child: ColoredBox(
                        color: palette.surface,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < tasks.length; i++)
                              IosTaskRow(
                                key: ValueKey('completed_${tasks[i].id}'),
                                task: tasks[i],
                                isEditing: editingTaskId == tasks[i].id,
                                focusRequestToken: focusRequestToken,
                                showBottomSeparator: i < tasks.length - 1,
                                onToggleComplete: () =>
                                    onToggleComplete(tasks[i].id),
                                onTextChanged: (val) =>
                                    onTextChanged(tasks[i].id, val),
                                onCommit: ({required bool createNextAfter}) =>
                                    onCommit(
                                  tasks[i].id,
                                  createNextAfter: createNextAfter,
                                ),
                                onRequestFocus: () =>
                                    onRequestFocus(tasks[i].id),
                                onBackspaceEmpty: () =>
                                    onBackspaceEmpty(tasks[i].id),
                                onDelete: () => onDelete(tasks[i].id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }
}
