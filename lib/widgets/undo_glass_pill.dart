import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Frosted floating Undo pill replacing Material SnackBar.
class UndoGlassPill extends StatelessWidget {
  const UndoGlassPill({
    super.key,
    required this.visible,
    required this.message,
    required this.onUndo,
  });

  final bool visible;
  final String message;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 320),
        curve: visible ? AppleSprings.subtleBounce : AppleSprings.smoothOut,
        offset: visible ? Offset.zero : const Offset(0, 1.5),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 210),
          opacity: visible ? 1.0 : 0.0,
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.toastBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.14),
                      width: ApplePalette.hairline,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF000000).withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppleTypography.subheadline(
                            CupertinoColors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          AppleHaptics.light();
                          onUndo();
                        },
                        child: Text(
                          'Undo',
                          style: AppleTypography.subheadline(
                            const Color(0xFF64B5FF),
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
