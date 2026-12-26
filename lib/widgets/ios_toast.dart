import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';

/// Frosted floating glass capsule toast for Undo delete actions (replaces
/// Material SnackBar entirely).
class IosUndoToast extends StatelessWidget {
  const IosUndoToast({
    super.key,
    required this.visible,
    required this.message,
    required this.onUndo,
    required this.onDismiss,
  });

  final bool visible;
  final String message;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 340),
        curve: visible ? IosSprings.subtleBounce : IosSprings.smoothOut,
        offset: visible ? Offset.zero : const Offset(0, 1.4),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          curve: IosSprings.smoothOut,
          opacity: visible ? 1.0 : 0.0,
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: palette.toastBackground,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.14),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF000000).withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message,
                        style: IosTypography.subheadline(
                          palette.toastForeground,
                        ),
                      ),
                      const SizedBox(width: 14),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          IosHaptics.tapLight();
                          onUndo();
                        },
                        child: Text(
                          'Undo',
                          style: IosTypography.subheadline(
                            palette.isDark
                                ? const Color(0xFF409CFF)
                                : const Color(0xFF64B5FF),
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
