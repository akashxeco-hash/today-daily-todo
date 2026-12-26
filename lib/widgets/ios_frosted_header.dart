import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';

/// Collapsible iOS Large Title navigation header with authentic frosted-glass
/// BackdropFilter morphing as the user scrolls down the vertical task list.
class IosFrostedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const IosFrostedHeaderDelegate({
    required this.topPadding,
    required this.eyebrowDate,
    required this.yesterdayIncompleteCount,
    required this.onTapYesterday,
    required this.onTapSettings,
    required this.palette,
  });

  final double topPadding;
  final String eyebrowDate;
  final int yesterdayIncompleteCount;
  final VoidCallback onTapYesterday;
  final VoidCallback onTapSettings;
  final IosPalette palette;

  static const double _compactBarHeight = 46.0;
  static const double _largeExtraHeight = 68.0;

  @override
  double get minExtent => topPadding + _compactBarHeight;

  @override
  double get maxExtent => topPadding + _compactBarHeight + _largeExtraHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final progress = (shrinkOffset / range).clamp(0.0, 1.0);

    // Frosted glass & hairline appear cleanly in the second half of collapse.
    final glassOpacity = ((progress - 0.35) / 0.55).clamp(0.0, 1.0);
    // Compact centered title fades in seamlessly right as large title leaves.
    final compactTitleOpacity = ((progress - 0.62) / 0.32).clamp(0.0, 1.0);
    // Large title fades smoothly and scales slightly as it scrolls beneath bar.
    final largeOpacity = (1.0 - (progress / 0.72)).clamp(0.0, 1.0);
    final largeSlideY = lerpDouble(0.0, -18.0, progress)!;

    // Slight scale polish when pulling down into elastic overscroll.
    final pullScale = shrinkOffset < 0
        ? (1.0 + (-shrinkOffset / 480.0).clamp(0.0, 0.08))
        : 1.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Frosted glass navigation chrome behind sticky title.
        Positioned.fill(
          child: Opacity(
            opacity: glassOpacity,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: ColoredBox(
                  color: palette.navBarGlass,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: IosPalette.hairlineWidth,
                      color: palette.navBarBorder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Solid seamless background while fully expanded so list stays crisp.
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: (1.0 - glassOpacity).clamp(0.0, 1.0),
              child: ColoredBox(color: palette.groupedBackground),
            ),
          ),
        ),

        // Large Title block ("SATURDAY, DECEMBER 26" + bold "Today").
        Positioned(
          left: IosPalette.horizontalMargin + 2,
          right: IosPalette.horizontalMargin + 2,
          bottom: 10,
          child: IgnorePointer(
            ignoring: largeOpacity < 0.1,
            child: Opacity(
              opacity: largeOpacity,
              child: Transform.translate(
                offset: Offset(0, largeSlideY),
                child: Transform.scale(
                  scale: pullScale,
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        eyebrowDate.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IosTypography.dateEyebrow(palette.labelSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Today',
                        maxLines: 1,
                        style: IosTypography.largeTitle(palette.labelPrimary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Compact top navigation bar (always pinned below status bar).
        Positioned(
          top: topPadding,
          left: 8,
          right: 8,
          height: _compactBarHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Compact centered "Today" title on scroll.
              IgnorePointer(
                child: Opacity(
                  opacity: compactTitleOpacity,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - compactTitleOpacity) * 5.0),
                    child: Text(
                      'Today',
                      style: IosTypography.navTitle(palette.labelPrimary),
                    ),
                  ),
                ),
              ),

              // Subtle top-right action buttons (Yesterday archive + Options).
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _IosHeaderIconButton(
                    icon: CupertinoIcons.clock,
                    semanticLabel: 'Yesterday history',
                    showBadgeDot: yesterdayIncompleteCount > 0,
                    badgeCount: yesterdayIncompleteCount,
                    palette: palette,
                    onPressed: onTapYesterday,
                  ),
                  const SizedBox(width: 2),
                  _IosHeaderIconButton(
                    icon: CupertinoIcons.ellipsis_circle,
                    semanticLabel: 'Options',
                    palette: palette,
                    onPressed: onTapSettings,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(IosFrostedHeaderDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding ||
        oldDelegate.eyebrowDate != eyebrowDate ||
        oldDelegate.yesterdayIncompleteCount != yesterdayIncompleteCount ||
        oldDelegate.palette != palette;
  }
}

class _IosHeaderIconButton extends StatelessWidget {
  const _IosHeaderIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.palette,
    required this.onPressed,
    this.showBadgeDot = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String semanticLabel;
  final IosPalette palette;
  final VoidCallback onPressed;
  final bool showBadgeDot;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: const EdgeInsets.all(8),
        minimumSize: const Size.square(40),
        pressedOpacity: 0.45,
        onPressed: () {
          IosHaptics.tapLight();
          onPressed();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, size: 22, color: palette.accent),
            if (showBadgeDot)
              Positioned(
                top: -2,
                right: -3,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.groupedBackground,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
