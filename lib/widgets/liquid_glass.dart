import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';

/// Floating circular iOS 26 Liquid Glass button (used for `<`, `X`, and action icons).
class LiquidGlassCircleButton extends StatelessWidget {
  const LiquidGlassCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 44.0,
    this.iconSize = 20.0,
    this.fillColor,
    this.iconColor,
    this.semanticLabel,
    this.glow = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;
  final Color? fillColor;
  final Color? iconColor;
  final String? semanticLabel;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final isSolid = fillColor != null;
    final bg = fillColor ??
        (palette.isDark
            ? const Color(0xCC242426)
            : const Color(0xE8FFFFFF));
    final fg = iconColor ?? (isSolid ? CupertinoColors.white : palette.labelPrimary);
    final rim = isSolid
        ? CupertinoColors.white.withValues(alpha: 0.25)
        : (palette.isDark
            ? CupertinoColors.white.withValues(alpha: 0.14)
            : const Color(0x18000000));

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppleHaptics.light();
          onPressed();
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: glow && fillColor != null
                    ? fillColor!.withValues(alpha: 0.42)
                    : const Color(0xFF000000)
                        .withValues(alpha: palette.isDark ? 0.38 : 0.10),
                blurRadius: glow ? 20 : 16,
                offset: Offset(0, glow ? 7 : 4),
              ),
            ],
          ),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: rim, width: 0.8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: iconSize, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating grouped Liquid Glass capsule sitting top-right of Home, Today,
/// Groceries, and Board screens (matching Screenshots 1, 3, 7, 8).
class LiquidGlassCapsule extends StatelessWidget {
  const LiquidGlassCapsule({
    super.key,
    required this.actions,
  });

  final List<LiquidGlassAction> actions;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final bg =
        palette.isDark ? const Color(0xCC242426) : const Color(0xE8FFFFFF);
    final rim = palette.isDark
        ? CupertinoColors.white.withValues(alpha: 0.14)
        : const Color(0x18000000);

    return Container(
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000)
                .withValues(alpha: palette.isDark ? 0.38 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: rim, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final act in actions)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(38, 38),
                    pressedOpacity: 0.45,
                    onPressed: () {
                      AppleHaptics.selection();
                      act.onPressed();
                    },
                    child: Icon(
                      act.icon,
                      size: act.size,
                      color: act.color ?? palette.labelPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LiquidGlassAction {
  const LiquidGlassAction({
    required this.icon,
    required this.onPressed,
    this.size = 20.0,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final double size;
  final Color? color;
}

/// Iconic iOS 26 floating circular `+` action button positioned bottom-right
/// (Blue on Home/Today/Board, Green on Groceries, Red on Scheduled).
class FloatingGlassAddButton extends StatelessWidget {
  const FloatingGlassAddButton({
    super.key,
    required this.color,
    required this.onPressed,
  });

  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCircleButton(
      icon: CupertinoIcons.add,
      size: 56,
      iconSize: 27,
      fillColor: color,
      iconColor: CupertinoColors.white,
      glow: true,
      semanticLabel: 'New Reminder',
      onPressed: onPressed,
    );
  }
}

/// Signature iOS 26 dashed/dotted empty circle row sitting at the bottom of
/// every section (Screenshots 1 & 3) for frictionless inline entry.
class DottedAddRow extends StatelessWidget {
  const DottedAddRow({
    super.key,
    required this.onTap,
    this.hint,
  });

  final VoidCallback onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppleHaptics.light();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 11, right: 16, top: 8, bottom: 10),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CustomPaint(
                painter: _DashedCirclePainter(
                  color: palette.labelTertiary,
                ),
              ),
            ),
            if (hint != null) ...[
              const SizedBox(width: 12),
              Text(
                hint!,
                style: TextStyle(
                  fontSize: 16,
                  color: palette.labelTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final rect = Offset.zero & size;
    final insetRect = rect.deflate(1.2);
    const dashes = 14;
    const step = (2 * math.pi) / dashes;
    const sweep = step * 0.42;

    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(insetRect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
