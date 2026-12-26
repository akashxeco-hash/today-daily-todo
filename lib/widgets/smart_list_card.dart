import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/reminder_enums.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import 'list_icon_badge.dart';

/// Authentic 2-column squircle Smart List card displayed on the Home Dashboard.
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

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);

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
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: AppleSprings.smoothOut,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 13, 11),
          decoration: ShapeDecoration(
            color: _pressed ? palette.pressedFill : palette.elevatedCard,
            shape: ApplePalette.squircle(ApplePalette.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListIconBadge.forSmart(
                    type: widget.type,
                    palette: palette,
                    size: 32,
                  ),
                  const Spacer(),
                  if (widget.type != SmartListType.completed ||
                      widget.count > 0)
                    Text(
                      '${widget.count}',
                      style: AppleTypography.smartCount(palette.labelPrimary),
                    )
                  else
                    Text(
                      '0',
                      style: AppleTypography.smartCount(palette.labelSecondary),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.type.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppleTypography.smartLabel(palette.labelSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
