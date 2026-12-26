import 'package:cupertino_ui/cupertino_ui.dart';

/// Semantic color tokens modeled directly after Apple's Human Interface
/// Guidelines for iOS Grouped Lists in Light and OLED Dark modes.
class IosPalette {
  const IosPalette._({
    required this.brightness,
    required this.groupedBackground,
    required this.surface,
    required this.elevatedSurface,
    required this.surfacePressed,
    required this.labelPrimary,
    required this.labelSecondary,
    required this.labelTertiary,
    required this.separator,
    required this.accent,
    required this.accentPressed,
    required this.destructive,
    required this.checkboxStroke,
    required this.navBarGlass,
    required this.navBarBorder,
    required this.dragShadow,
    required this.sheetGrabber,
    required this.pillFill,
    required this.toastBackground,
    required this.toastForeground,
  });

  final Brightness brightness;
  final Color groupedBackground;
  final Color surface;
  final Color elevatedSurface;
  final Color surfacePressed;
  final Color labelPrimary;
  final Color labelSecondary;
  final Color labelTertiary;
  final Color separator;
  final Color accent;
  final Color accentPressed;
  final Color destructive;
  final Color checkboxStroke;
  final Color navBarGlass;
  final Color navBarBorder;
  final Color dragShadow;
  final Color sheetGrabber;
  final Color pillFill;
  final Color toastBackground;
  final Color toastForeground;

  bool get isDark => brightness == Brightness.dark;

  static const IosPalette light = IosPalette._(
    brightness: Brightness.light,
    groupedBackground: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFFFFFFF),
    surfacePressed: Color(0xFFE5E5EA),
    labelPrimary: Color(0xFF000000),
    labelSecondary: Color(0xFF8E8E93),
    labelTertiary: Color(0xFFC7C7CC),
    separator: Color(0xFFC6C6C8),
    accent: Color(0xFF007AFF),
    accentPressed: Color(0xFF005EC4),
    destructive: Color(0xFFFF3B30),
    checkboxStroke: Color(0xFFC6C6C8),
    navBarGlass: Color(0xD4F2F2F7), // ~83% translucent frosted iOS bar
    navBarBorder: Color(0x3D3C3C43),
    dragShadow: Color(0x28000000),
    sheetGrabber: Color(0x4D3C3C43),
    pillFill: Color(0x14787880),
    toastBackground: Color(0xE61C1C1E),
    toastForeground: Color(0xFFFFFFFF),
  );

  static const IosPalette dark = IosPalette._(
    brightness: Brightness.dark,
    groupedBackground: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    elevatedSurface: Color(0xFF2C2C2E),
    surfacePressed: Color(0xFF2C2C2E),
    labelPrimary: Color(0xFFFFFFFF),
    labelSecondary: Color(0xFF8E8E93),
    labelTertiary: Color(0xFF48484A),
    separator: Color(0xFF38383A),
    accent: Color(0xFF0A84FF),
    accentPressed: Color(0xFF409CFF),
    destructive: Color(0xFFFF453A),
    checkboxStroke: Color(0xFF636366),
    navBarGlass: Color(0xCC0D0D0F), // Frosted OLED obsidian glass
    navBarBorder: Color(0x4D545458),
    dragShadow: Color(0x88000000),
    sheetGrabber: Color(0x66EBEBF5),
    pillFill: Color(0x29787880),
    toastBackground: Color(0xEB2C2C2E),
    toastForeground: Color(0xFFFFFFFF),
  );

  static IosPalette of(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    return brightness == Brightness.dark ? dark : light;
  }

  /// Hairline divider thickness in logical pixels (matches iOS 0.5dp rule).
  static const double hairlineWidth = 0.5;

  /// Squircle corner radius for iOS grouped inset cards.
  static const double cardRadius = 15.0;

  /// Outer horizontal gutter of iOS inset grouped lists.
  static const double horizontalMargin = 16.0;

  /// Left inset from card edge to task text / separator start.
  static const double textInset = 52.0;

  /// Authentic iOS continuous-curve squircle shape.
  static RoundedSuperellipseBorder squircle([double radius = cardRadius]) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    );
  }
}
