import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// Shared Apple-tuned spring physics, curves, and haptic feedback presets.
class IosSprings {
  const IosSprings._();

  /// Snappy UIKit default spring (response ~0.32s, dampingFraction ~0.82).
  static const SpringDescription snappy = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 33.5,
  );

  /// Elastic interactive spring used for swipe-back snap and drag drop.
  static const SpringDescription interactive = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 26.5,
  );

  /// Gentle fluid spring for collapsing sections and sheet transitions.
  static const SpringDescription gentle = SpringDescription(
    mass: 1.0,
    stiffness: 260.0,
    damping: 28.0,
  );

  /// Subtle bouncy spring for checkbox completion micro-pop.
  static const SpringDescription checkboxPop = SpringDescription(
    mass: 0.9,
    stiffness: 520.0,
    damping: 22.0,
  );

  /// Smooth deceleration curve approximating UISpringTimingParameters(damping: 1.0).
  static const Curve smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Springy overshoot curve for micro-interactions.
  static const Curve subtleBounce = Cubic(0.25, 1.25, 0.45, 1.0);

  /// Custom scroll physics delivering authentic iOS rubber-band overscroll
  /// on Android with zero Material glow or stretch effect.
  static const ScrollPhysics scrollPhysics = BouncingScrollPhysics(
    decelerationRate: ScrollDecelerationRate.normal,
    parent: AlwaysScrollableScrollPhysics(),
  );
}

/// Centralized haptic feedback vocabulary mimicking Apple's Taptic Engine.
class IosHaptics {
  const IosHaptics._();

  /// Crisp light tap when checking/unchecking a task or tapping an icon.
  static Future<void> tapLight() => HapticFeedback.lightImpact();

  /// Subtle tick when picking up a reordered task or toggling a section.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Firmer confirmation bump on full-swipe delete or task drop.
  static Future<void> bumpMedium() => HapticFeedback.mediumImpact();

  /// Gentle vibration when hitting an elastic threshold.
  static Future<void> threshold() => HapticFeedback.selectionClick();
}

/// App-wide ScrollBehavior stripping all Android Material overscroll glow and
/// stretch indicators in favor of pure iOS rubber-band bounce.
class IosScrollBehavior extends CupertinoScrollBehavior {
  const IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      IosSprings.scrollPhysics;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
