import 'package:cupertino_ui/cupertino_ui.dart';

/// Dynamic Type scale calibrated to Apple SF Pro Display / SF Pro Text optical
/// metrics using the locally bundled Inter font family (100% offline).
class AppleTypography {
  const AppleTypography._();

  static const String fontFamily = 'Inter';

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// 34pt Bold — Large Title inside list detail views.
  static TextStyle largeTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
        color: color,
      );

  /// 28pt Bold — Smart List big tabular counter.
  static TextStyle smartCount(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.05,
        color: color,
        fontFeatures: tabular,
      );

  /// 22pt Bold — My Lists / Tags section header.
  static TextStyle sectionTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.2,
        color: color,
      );

  /// 17pt SemiBold — navigation bar title & modal actions.
  static TextStyle navTitle(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.2,
        color: color,
      );

  /// 17pt Regular — primary reminder body & row text.
  static TextStyle body(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.35,
        height: 1.28,
        color: color,
      );

  /// 16pt SemiBold — Smart List card title.
  static TextStyle smartLabel(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.2,
        color: color,
      );

  /// 15pt Regular — secondary inspector labels.
  static TextStyle subheadline(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.22,
        height: 1.3,
        color: color,
      );

  /// 14pt Regular — reminder notes & subtitle text.
  static TextStyle notes(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.15,
        height: 1.28,
        color: color,
      );

  /// 13pt Regular — due date badge, URL pill, metadata.
  static TextStyle footnote(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.08,
        height: 1.25,
        color: color,
      );

  /// 13pt SemiBold — date eyebrows & section headers.
  static TextStyle eyebrow(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
        height: 1.2,
        color: color,
      );

  /// 12pt Medium — swipe action labels & tiny tag pills.
  static TextStyle caption(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.05,
        height: 1.2,
        color: color,
      );
}
