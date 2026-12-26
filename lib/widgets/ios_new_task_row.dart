import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';

/// Inline frictionless "+ New Task" button sitting at the bottom of the active
/// task card, styled cleanly like Apple Reminders.
class IosNewTaskRow extends StatelessWidget {
  const IosNewTaskRow({
    super.key,
    required this.onTap,
    required this.showTopSeparator,
  });

  final VoidCallback onTap;
  final bool showTopSeparator;

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    return Semantics(
      button: true,
      label: 'New Task',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          IosHaptics.tapLight();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showTopSeparator)
              Padding(
                padding: const EdgeInsets.only(left: IosPalette.textInset),
                child: Container(
                  height: IosPalette.hairlineWidth,
                  color: palette.separator,
                ),
              ),
            SizedBox(
              height: 50,
              child: Row(
                children: [
                  SizedBox(
                    width: IosPalette.textInset,
                    child: Center(
                      child: Container(
                        width: 23,
                        height: 23,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(
                            alpha: palette.isDark ? 0.22 : 0.12,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.add,
                          size: 15,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'New Task',
                      style: IosTypography.actionRow(palette.labelSecondary),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
