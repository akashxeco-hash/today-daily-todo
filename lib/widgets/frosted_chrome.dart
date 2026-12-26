import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Translucent frosted-glass bottom toolbar matching Apple Reminders' Liquid
/// Glass bar (`+ New Reminder` on left, optional right action).
class FrostedBottomToolbar extends StatelessWidget {
  const FrostedBottomToolbar({
    super.key,
    required this.leftLabel,
    required this.onLeftTap,
    this.leftColor,
    this.rightLabel,
    this.onRightTap,
    this.customContent,
  });

  final String leftLabel;
  final VoidCallback onLeftTap;
  final Color? leftColor;
  final String? rightLabel;
  final VoidCallback? onRightTap;
  final Widget? customContent;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final accent = leftColor ?? palette.blue;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            14,
            8,
            16,
            bottomPad > 0 ? bottomPad + 6 : 12,
          ),
          decoration: BoxDecoration(
            color: palette.glassBar,
            border: Border(
              top: BorderSide(
                color: palette.glassBorder,
                width: ApplePalette.hairline,
              ),
            ),
          ),
          child: customContent ??
              Row(
                children: [
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    pressedOpacity: 0.45,
                    onPressed: () {
                      AppleHaptics.light();
                      onLeftTap();
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            CupertinoIcons.add,
                            size: 15,
                            color: CupertinoColors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          leftLabel,
                          style: AppleTypography.navTitle(accent),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (rightLabel != null && onRightTap != null)
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      pressedOpacity: 0.45,
                      onPressed: () {
                        AppleHaptics.selection();
                        onRightTap!();
                      },
                      child: Text(
                        rightLabel!,
                        style: AppleTypography.body(palette.blue),
                      ),
                    ),
                ],
              ),
        ),
      ),
    );
  }
}

/// Collapsible Apple Reminders Large Title header that smoothly morphs into a
/// centered compact frosted-glass navigation bar with 0.5dp hairline divider.
class CollapsibleRemindersHeader extends SliverPersistentHeaderDelegate {
  const CollapsibleRemindersHeader({
    required this.topPadding,
    required this.title,
    required this.accentColor,
    required this.palette,
    required this.onBack,
    this.subtitle,
    this.countText,
    this.trailing,
    this.backLabel = 'Lists',
  });

  final double topPadding;
  final String title;
  final Color accentColor;
  final ApplePalette palette;
  final VoidCallback onBack;
  final String? subtitle;
  final String? countText;
  final Widget? trailing;
  final String backLabel;

  static const double _barHeight = 44.0;
  double get _extraHeight => subtitle != null ? 72.0 : 54.0;

  @override
  double get minExtent => topPadding + _barHeight;

  @override
  double get maxExtent => topPadding + _barHeight + _extraHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final progress = (shrinkOffset / range).clamp(0.0, 1.0);
    final glassOpacity = ((progress - 0.32) / 0.52).clamp(0.0, 1.0);
    final compactOpacity = ((progress - 0.62) / 0.30).clamp(0.0, 1.0);
    final largeOpacity = (1.0 - (progress / 0.72)).clamp(0.0, 1.0);
    final largeShiftY = lerpDouble(0.0, -16.0, progress)!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Frosted glass sticky backing.
        Positioned.fill(
          child: Opacity(
            opacity: glassOpacity,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: ColoredBox(
                  color: palette.glassBar,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: ApplePalette.hairline,
                      color: palette.glassBorder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Seamless solid canvas background when expanded.
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: (1.0 - glassOpacity).clamp(0.0, 1.0),
              child: ColoredBox(color: palette.groupedCanvas),
            ),
          ),
        ),
        // Large Title tinted in the list's accent color.
        Positioned(
          left: 16,
          right: 16,
          bottom: 8,
          child: IgnorePointer(
            ignoring: largeOpacity < 0.08,
            child: Opacity(
              opacity: largeOpacity,
              child: Transform.translate(
                offset: Offset(0, largeShiftY),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppleTypography.largeTitle(accentColor),
                          ),
                        ),
                        if (countText != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            countText!,
                            style: AppleTypography.smartCount(
                              palette.labelSecondary,
                            ).copyWith(fontSize: 26),
                          ),
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        style: AppleTypography.eyebrow(palette.labelSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        // Always-pinned top bar row (< Lists | compact title | ...).
        Positioned(
          top: topPadding,
          left: 6,
          right: 8,
          height: _barHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(44, 40),
                  pressedOpacity: 0.45,
                  onPressed: onBack,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.chevron_back,
                        size: 23,
                        color: palette.blue,
                      ),
                      Text(
                        backLabel,
                        style: AppleTypography.body(palette.blue),
                      ),
                    ],
                  ),
                ),
              ),
              IgnorePointer(
                child: Opacity(
                  opacity: compactOpacity,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - compactOpacity) * 5.0),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppleTypography.navTitle(palette.labelPrimary),
                    ),
                  ),
                ),
              ),
              if (trailing != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: trailing!,
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(CollapsibleRemindersHeader oldDelegate) {
    return oldDelegate.topPadding != topPadding ||
        oldDelegate.title != title ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.palette != palette ||
        oldDelegate.subtitle != subtitle ||
        oldDelegate.countText != countText ||
        oldDelegate.trailing != trailing;
  }
}
