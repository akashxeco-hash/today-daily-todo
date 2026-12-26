import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';

import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';

/// Circular iOS Reminders-style checkbox with spring bounce micro-interaction,
/// progressive checkmark stroke animation, and crisp Taptic-style light tap.
class IosCheckbox extends StatefulWidget {
  const IosCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  final bool checked;
  final VoidCallback onChanged;
  final String? semanticLabel;
  final bool enabled;

  @override
  State<IosCheckbox> createState() => _IosCheckboxState();
}

class _IosCheckboxState extends State<IosCheckbox>
    with TickerProviderStateMixin {
  late final AnimationController _checkController;
  late final AnimationController _scaleController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.checked ? 1.0 : 0.0,
    );
    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(IosCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked != widget.checked) {
      if (widget.checked) {
        _checkController.forward(from: _checkController.value);
      } else {
        _checkController.reverse(from: _checkController.value);
      }
    }
  }

  @override
  void dispose() {
    _checkController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (!widget.enabled) return;
    _isPressed = true;
    _scaleController.animateWith(
      SpringSimulation(
        IosSprings.checkboxPop,
        _scaleController.value,
        0.84,
        0.0,
      ),
    );
  }

  void _handleTapCancel() {
    if (!_isPressed) return;
    _isPressed = false;
    _springBack(velocity: 0.0);
  }

  void _handleTap() {
    if (!widget.enabled) return;
    _isPressed = false;
    IosHaptics.tapLight();
    _springBack(velocity: widget.checked ? 1.2 : 3.4);
    widget.onChanged();
  }

  void _springBack({required double velocity}) {
    _scaleController.animateWith(
      SpringSimulation(
        IosSprings.checkboxPop,
        _scaleController.value,
        1.0,
        velocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);
    return Semantics(
      checked: widget.checked,
      button: true,
      label: widget.semanticLabel ?? (widget.checked ? 'Mark incomplete' : 'Mark complete'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTapCancel: _handleTapCancel,
        onTap: _handleTap,
        child: SizedBox(
          width: 52,
          height: 48,
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_checkController, _scaleController]),
              builder: (context, _) {
                final t = _checkController.value.clamp(0.0, 1.0);
                final scale = _scaleController.value.clamp(0.76, 1.18);
                return Transform.scale(
                  scale: scale,
                  child: CustomPaint(
                    size: const Size.square(23),
                    painter: _IosCheckboxPainter(
                      progress: t,
                      strokeColor: palette.checkboxStroke,
                      fillColor: palette.accent,
                      checkColor: CupertinoColors.white,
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

class _IosCheckboxPainter extends CustomPainter {
  const _IosCheckboxPainter({
    required this.progress,
    required this.strokeColor,
    required this.fillColor,
    required this.checkColor,
  });

  final double progress;
  final Color strokeColor;
  final Color fillColor;
  final Color checkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 1.7) / 2;

    // Smooth background fill expansion.
    if (progress > 0.0) {
      final fillPaint = Paint()
        ..color = fillColor.withValues(alpha: (progress * 1.15).clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius * (0.65 + 0.35 * progress), fillPaint);
    }

    // Crisp outer ring cross-fading from muted gray to accent blue.
    final ringColor = Color.lerp(strokeColor, fillColor, progress)!;
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65;
    canvas.drawCircle(center, radius, ringPaint);

    // Progressive checkmark stroke drawn left-to-right.
    if (progress > 0.12) {
      final drawT = ((progress - 0.12) / 0.88).clamp(0.0, 1.0);
      final path = Path()
        ..moveTo(size.width * 0.27, size.height * 0.52)
        ..lineTo(size.width * 0.43, size.height * 0.68)
        ..lineTo(size.width * 0.74, size.height * 0.34);

      final metric = path.computeMetrics().first;
      final subPath = metric.extractPath(0.0, metric.length * drawT);

      final checkPaint = Paint()
        ..color = checkColor.withValues(alpha: drawT.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(subPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(_IosCheckboxPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.checkColor != checkColor;
}
