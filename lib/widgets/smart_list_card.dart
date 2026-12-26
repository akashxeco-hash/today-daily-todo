import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/reminder_enums.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Vibrant iOS 26 Liquid Glass gradient Smart List squircle card matching
/// Screenshot 7 pixel-for-pixel.
class SmartListCard extends StatefulWidget {
  const SmartListCard({
    super.key,
    required this.type,
    required this.count,
    required this.onTap,
  });

  final SmartListType type;
  final int count;
  final VoidCallback onTap;

  @override
  State<SmartListCard> createState() => _SmartListCardState();
}

class _SmartListCardState extends State<SmartListCard> {
  bool _pressed = false;

  LinearGradient _gradientFor(SmartListType type) => switch (type) {
        SmartListType.today => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF83CEFF), Color(0xFF429CFF), Color(0xFF0A84FF)],
          ),
        SmartListType.scheduled => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF3A1A6), Color(0xFFEB6B73), Color(0xFFDD4B55)],
          ),
        SmartListType.all => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF66666B), Color(0xFF3E3E42), Color(0xFF232326)],
          ),
        SmartListType.flagged => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF9CFA0), Color(0xFFF4AD66), Color(0xFFEB8E38)],
          ),
        SmartListType.urgent => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF29DB9), Color(0xFFEC6E96), Color(0xFFDE4C7A)],
          ),
        SmartListType.groceries => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF93DFB6), Color(0xFF63C98D), Color(0xFF3BB26E)],
          ),
        SmartListType.completed => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFB4BAC4), Color(0xFF8E96A3), Color(0xFF6D7582)],
          ),
      };

  Color _shadowColor(SmartListType type) => switch (type) {
        SmartListType.today => const Color(0xFF268BFF),
        SmartListType.scheduled => const Color(0xFFE35760),
        SmartListType.all => const Color(0xFF2C2C30),
        SmartListType.flagged => const Color(0xFFED963E),
        SmartListType.urgent => const Color(0xFFE45884),
        SmartListType.groceries => const Color(0xFF47BB7A),
        SmartListType.completed => const Color(0xFF7B8390),
      };

  Widget _glyphFor(SmartListType type) {
    if (type == SmartListType.today) {
      final day = DateTime.now().day;
      return Container(
        width: 24,
        height: 23,
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(5.5),
        ),
        child: Column(
          children: [
            Container(
              height: 6,
              decoration: const BoxDecoration(
                color: Color(0x40429CFF),
                borderRadius: BorderRadius.vertical(top: Radius.circular(5.5)),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  '$day',
                  style: const TextStyle(
                    fontFamily: AppleTypography.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    color: Color(0xFF1F87FF),
                    fontFeatures: AppleTypography.tabular,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final icon = switch (type) {
      SmartListType.scheduled => CupertinoIcons.calendar,
      SmartListType.all => CupertinoIcons.tray_fill,
      SmartListType.flagged => CupertinoIcons.flag_fill,
      SmartListType.urgent => CupertinoIcons.alarm_fill,
      SmartListType.groceries => CupertinoIcons.cart_fill,
      SmartListType.completed => CupertinoIcons.checkmark_alt_circle_fill,
      SmartListType.today => CupertinoIcons.calendar_today,
    };

    return Icon(icon, size: 24, color: CupertinoColors.white);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        AppleHaptics.selection();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: AppleSprings.smoothOut,
        child: Container(
          height: 82,
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
          decoration: BoxDecoration(
            gradient: _gradientFor(widget.type),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.28),
              width: 0.7,
            ),
            boxShadow: [
              BoxShadow(
                color: _shadowColor(widget.type).withValues(alpha: 0.26),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _glyphFor(widget.type),
                  const Spacer(),
                  Text(
                    '${widget.count}',
                    style: AppleTypography.smartCount(CupertinoColors.white)
                        .copyWith(fontSize: 27),
                  ),
                ],
              ),
              Text(
                widget.type.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppleTypography.smartLabel(
                  CupertinoColors.white.withValues(alpha: 0.96),
                ).copyWith(fontSize: 15.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
