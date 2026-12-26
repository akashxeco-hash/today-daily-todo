import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';

import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';

/// Authentic Apple Reminders circular checkbox:
/// - Unchecked: clean muted gray outer ring.
/// - Checked: spring bounce, colored outer ring + filled inner circle dot.
class ReminderCheckbox extends StatefulWidget {
  const ReminderCheckbox({
    super.key,
    required this.checked,
    required this.accentColor,
    required this.onChanged,
    this.size = 24.0,
    this.semanticLabel,
  });

  final bool checked;
  final Color accentColor;
  final VoidCallback onChanged;
  final double size;
  final String? semanticLabel;

  @override
  State<ReminderCheckbox> createState() => _ReminderCheckboxState();
}

class _ReminderCheckboxState extends State<ReminderCheckbox>
    with TickerProviderStateMixin {
  late final AnimationController _fillCtrl;
  late final AnimationController _scaleCtrl;

  @override
  void initState() {
    super.initState();
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: widget.checked ? 1.0 : 0.0,
    );
    _scaleCtrl = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(ReminderCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked != widget.checked) {
      if (widget.checked) {
        _fillCtrl.forward();
      } else {
        _fillCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    return Semantics(
      button: true,
      checked: widget.checked,
      label: widget.semanticLabel ??
          (widget.checked ? 'Mark incomplete' : 'Mark complete'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          _scaleCtrl.animateWith(
            SpringSimulation(AppleSprings.checkboxPop, _scaleCtrl.value, 0.84, 0),
          );
        },
        onTapCancel: () {
          _scaleCtrl.animateWith(
            SpringSimulation(AppleSprings.checkboxPop, _scaleCtrl.value, 1.0, 0),
          );
        },
        onTap: () {
          AppleHaptics.light();
          _scaleCtrl.animateWith(
            SpringSimulation(
              AppleSprings.checkboxPop,
              _scaleCtrl.value,
              1.0,
              widget.checked ? 1.2 : 3.6,
            ),
          );
          widget.onChanged();
        },
        child: SizedBox(
          width: widget.size + 22,
          height: widget.size + 20,
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_fillCtrl, _scaleCtrl]),
              builder: (context, _) {
                return Transform.scale(
                  scale: _scaleCtrl.value.clamp(0.75, 1.18),
                  child: CustomPaint(
                    size: Size.square(widget.size),
                    painter: _AppleRingPainter(
                      progress: _fillCtrl.value.clamp(0.0, 1.0),
                      ringColor: palette.checkboxRing,
                      accentColor: widget.accentColor,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AppleRingPainter extends CustomPainter {
  const _AppleRingPainter({
    required this.progress,
    required this.ringColor,
    required this.accentColor,
  });

  final double progress;
  final Color ringColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.width - 1.8) / 2;

    final currentRing = Color.lerp(ringColor, accentColor, progress)!;
    final outerPaint = Paint()
      ..color = currentRing
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 + (0.25 * progress);
    canvas.drawCircle(center, outerRadius, outerPaint);

    // Classic Apple Reminders filled inner dot leaving a crisp ring gap.
    if (progress > 0.0) {
      final dotRadius = (outerRadius - 3.3) * (0.4 + 0.6 * progress);
      final dotPaint = Paint()
        ..color = accentColor.withValues(alpha: progress)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_AppleRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.accentColor != accentColor;
}
