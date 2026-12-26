import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/preferences_store.dart';
import '../state/daily_tasks_controller.dart';
import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';

/// Minimalist iOS-style options sheet offering Appearance control, Completed
/// section auto-move toggle, and a CupertinoActionSheet-guarded Clear action.
Future<void> showIosSettingsSheet({
  required BuildContext context,
  required DailyTasksController controller,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (context) => _IosSettingsSheet(controller: controller),
  );
}

class _IosSettingsSheet extends StatelessWidget {
  const _IosSettingsSheet({required this.controller});

  final DailyTasksController controller;

  void _confirmClearCompleted(BuildContext context, int count) {
    IosHaptics.tapLight();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetCtx) => CupertinoActionSheet(
        title: const Text('Clear Completed Tasks?'),
        message: Text(
          count == 1
              ? 'This permanently removes 1 completed task from today.'
              : 'This permanently removes $count completed tasks from today.',
        ),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              IosHaptics.bumpMedium();
              Navigator.of(sheetCtx).pop();
              controller.clearCompletedToday();
              Navigator.of(context).pop();
            },
            child: const Text('Clear Completed'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(sheetCtx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final completedCount = controller.completedNonEmptyCount;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              color: palette.groupedBackground.withValues(alpha: 0.94),
              padding: EdgeInsets.fromLTRB(
                16,
                9,
                16,
                bottomInset > 0 ? bottomInset + 14 : 22,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: palette.sheetGrabber,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 0, 14),
                    child: Row(
                      children: [
                        Text(
                          'Options',
                          style: IosTypography.sheetTitle(palette.labelPrimary),
                        ),
                        const Spacer(),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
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

                  // Appearance segmented control.
                  ClipPath(
                    clipper: ShapeBorderClipper(shape: IosPalette.squircle()),
                    child: ColoredBox(
                      color: palette.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Appearance',
                              style: IosTypography.taskBody(
                                palette.labelPrimary,
                              ).copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoSlidingSegmentedControl<
                                  AppThemePreference>(
                                groupValue: controller.themePreference,
                                onValueChanged: (value) {
                                  if (value == null) return;
                                  IosHaptics.selection();
                                  controller.setThemePreference(value);
                                },
                                children: {
                                  for (final pref in AppThemePreference.values)
                                    pref: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
                                      ),
                                      child: Text(
                                        pref.label,
                                        style: IosTypography.footnote(
                                          palette.labelPrimary,
                                        ).copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Behavior toggles & actions.
                  ClipPath(
                    clipper: ShapeBorderClipper(shape: IosPalette.squircle()),
                    child: ColoredBox(
                      color: palette.surface,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Move Completed to Section',
                                        style: IosTypography.taskBody(
                                          palette.labelPrimary,
                                        ).copyWith(fontSize: 16),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Glide checked tasks below the list',
                                        style: IosTypography.footnote(
                                          palette.labelSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoSwitch(
                                  value: controller.moveCompletedToSection,
                                  activeTrackColor: palette.accent,
                                  onChanged: (value) {
                                    IosHaptics.selection();
                                    controller.setMoveCompletedToSection(value);
                                  },
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 14),
                            child: Container(
                              height: IosPalette.hairlineWidth,
                              color: palette.separator,
                            ),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            pressedOpacity: 0.45,
                            onPressed: completedCount == 0
                                ? null
                                : () => _confirmClearCompleted(
                                      context,
                                      completedCount,
                                    ),
                            child: Row(
                              children: [
                                Text(
                                  completedCount == 0
                                      ? 'Clear Completed Tasks'
                                      : 'Clear Completed Tasks ($completedCount)',
                                  style: IosTypography.taskBody(
                                    completedCount == 0
                                        ? palette.labelTertiary
                                        : palette.destructive,
                                  ).copyWith(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Text(
                    'All tasks are stored offline on this device and automatically start fresh each day at midnight.',
                    textAlign: TextAlign.center,
                    style: IosTypography.footnote(palette.labelSecondary),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
