import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// Shared Apple-tuned spring physics, curves, scroll physics, and haptics.
class AppleSprings {
  const AppleSprings._();

  static const SpringDescription snappy = SpringDescription(
    mass: 1.0,
    stiffness: 430.0,
    damping: 33.0,
  );

  static const SpringDescription interactive = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 27.0,
  );

  static const SpringDescription checkboxPop = SpringDescription(
    mass: 0.85,
    stiffness: 540.0,
    damping: 21.0,
  );

  static const Curve smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve subtleBounce = Cubic(0.25, 1.26, 0.45, 1.0);

  /// Authentic iOS rubber-band overscroll everywhere in the app.
  static const ScrollPhysics scrollPhysics = BouncingScrollPhysics(
    decelerationRate: ScrollDecelerationRate.normal,
    parent: AlwaysScrollableScrollPhysics(),
  );
}

/// Centralized haptic feedback mapping to Apple's Taptic Engine.
class AppleHaptics {
  const AppleHaptics._();

  /// Checkbox completion, switch toggle, button tap.
  static Future<void> light() => HapticFeedback.lightImpact();

  /// Full-swipe delete threshold & drag-reorder lift.
  static Future<void> medium() => HapticFeedback.mediumImpact();

  /// Picker wheel ticks, date taps, sort selection.
  static Future<void> selection() => HapticFeedback.selectionClick();
}

/// Strips Android overscroll glow/stretch indicators app-wide.
class AppleScrollBehavior extends CupertinoScrollBehavior {
  const AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      AppleSprings.scrollPhysics;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
