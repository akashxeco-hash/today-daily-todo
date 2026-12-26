import 'package:cupertino_ui/cupertino_ui.dart';

/// Typography ramp calibrated to Apple's SF Pro Display / SF Pro Text optical
/// metrics using the locally bundled Inter font family (100% offline).
class IosTypography {
  const IosTypography._();

  static const String fontFamily = 'Inter';

  /// 34pt Bold, tight tracking — iOS Large Title ("Today").
  static TextStyle largeTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        height: 1.12,
        color: color,
      );

  /// 17pt SemiBold — compact centered navigation bar title.
  static TextStyle navTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.25,
        color: color,
      );

  /// 13pt SemiBold uppercase-friendly — muted weekday & date eyebrow.
  static TextStyle dateEyebrow(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.45,
        height: 1.25,
        color: color,
      );

  /// 17pt Regular — primary task text matching iOS Reminders body.
  static TextStyle taskBody(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.35,
        height: 1.32,
        color: color,
      );

  /// 17pt Medium — subtle CTA row ("+ New Task").
  static TextStyle actionRow(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.35,
        height: 1.3,
        color: color,
      );

  /// 15pt SemiBold — collapsible section header ("Completed").
  static TextStyle sectionHeader(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
        height: 1.2,
        color: color,
      );

  /// 15pt Regular — secondary labels & modal list items.
  static TextStyle subheadline(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.2,
        height: 1.35,
        color: color,
      );

  /// 13pt Regular — quiet footers and timestamps.
  static TextStyle footnote(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.08,
        height: 1.35,
        color: color,
      );

  /// 15pt Medium — swipe action label ("Delete").
  static TextStyle swipeAction(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        color: color,
      );

  /// 20pt Bold — modal sheet title.
  static TextStyle sheetTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: color,
      );

  /// Tabular figures for crisp counters ("3/5" or "2 completed").
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];
}
