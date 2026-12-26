import 'package:cupertino_ui/cupertino_ui.dart';

/// Named Apple Reminders list accent color swatch (12 authentic HIG colors).
class AppleSwatch {
  const AppleSwatch({
    required this.key,
    required this.label,
    required this.light,
    required this.dark,
  });

  final String key;
  final String label;
  final Color light;
  final Color dark;

  Color resolve(bool isDark) => isDark ? dark : light;
}

/// Complete Light & true OLED Dark semantic palette matching Apple's iOS
/// Human Interface Guidelines for Reminders.
class ApplePalette {
  const ApplePalette._({
    required this.brightness,
    required this.groupedCanvas,
    required this.elevatedCard,
    required this.secondaryElevated,
    required this.pressedFill,
    required this.labelPrimary,
    required this.labelSecondary,
    required this.labelTertiary,
    required this.separator,
    required this.blue,
    required this.red,
    required this.orange,
    required this.yellow,
    required this.green,
    required this.charcoal,
    required this.slate,
    required this.glassBar,
    required this.glassBorder,
    required this.pillFill,
    required this.searchFill,
    required this.checkboxRing,
    required this.dragShadow,
    required this.grabber,
    required this.toastBg,
  });

  final Brightness brightness;
  final Color groupedCanvas;
  final Color elevatedCard;
  final Color secondaryElevated;
  final Color pressedFill;
  final Color labelPrimary;
  final Color labelSecondary;
  final Color labelTertiary;
  final Color separator;
  final Color blue;
  final Color red;
  final Color orange;
  final Color yellow;
  final Color green;
  final Color charcoal;
  final Color slate;
  final Color glassBar;
  final Color glassBorder;
  final Color pillFill;
  final Color searchFill;
  final Color checkboxRing;
  final Color dragShadow;
  final Color grabber;
  final Color toastBg;

  bool get isDark => brightness == Brightness.dark;

  static const ApplePalette light = ApplePalette._(
    brightness: Brightness.light,
    groupedCanvas: Color(0xFFF2F2F7),
    elevatedCard: Color(0xFFFFFFFF),
    secondaryElevated: Color(0xFFF7F7FA),
    pressedFill: Color(0xFFE5E5EA),
    labelPrimary: Color(0xFF000000),
    labelSecondary: Color(0xFF8E8E93),
    labelTertiary: Color(0xFFC7C7CC),
    separator: Color(0xFFC6C6C8),
    blue: Color(0xFF007AFF),
    red: Color(0xFFFF3B30),
    orange: Color(0xFFFF9500),
    yellow: Color(0xFFFFCC00),
    green: Color(0xFF34C759),
    charcoal: Color(0xFF5A5A5E),
    slate: Color(0xFF8E8E93),
    glassBar: Color(0xCCF2F2F7),
    glassBorder: Color(0x3D3C3C43),
    pillFill: Color(0x16787880),
    searchFill: Color(0x1F767680),
    checkboxRing: Color(0xFFC6C6C8),
    dragShadow: Color(0x2B000000),
    grabber: Color(0x4D3C3C43),
    toastBg: Color(0xEB1C1C1E),
  );

  static const ApplePalette dark = ApplePalette._(
    brightness: Brightness.dark,
    groupedCanvas: Color(0xFF000000),
    elevatedCard: Color(0xFF1C1C1E),
    secondaryElevated: Color(0xFF2C2C2E),
    pressedFill: Color(0xFF2C2C2E),
    labelPrimary: Color(0xFFFFFFFF),
    labelSecondary: Color(0xFF8E8E93),
    labelTertiary: Color(0xFF48484A),
    separator: Color(0xFF38383A),
    blue: Color(0xFF0A84FF),
    red: Color(0xFFFF453A),
    orange: Color(0xFFFF9F0A),
    yellow: Color(0xFFFFD60A),
    green: Color(0xFF30D158),
    charcoal: Color(0xFF5A5A5E),
    slate: Color(0xFF636366),
    glassBar: Color(0xCC0B0B0D),
    glassBorder: Color(0x52545458),
    pillFill: Color(0x2E787880),
    searchFill: Color(0x33767680),
    checkboxRing: Color(0xFF5A5A5E),
    dragShadow: Color(0x99000000),
    grabber: Color(0x66EBEBF5),
    toastBg: Color(0xED2C2C2E),
  );

  static ApplePalette of(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    return brightness == Brightness.dark ? dark : light;
  }

  /// Hairline divider thickness matching iOS 0.5dp rule.
  static const double hairline = 0.5;

  /// Squircle corner radius for grouped inset cards & Smart List tiles.
  static const double cardRadius = 14.0;

  /// Standard horizontal gutter for inset grouped layouts.
  static const double gutter = 16.0;

  /// Authentic iOS continuous-curve squircle shape.
  static RoundedSuperellipseBorder squircle([double radius = cardRadius]) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    );
  }

  /// 12 authentic Apple Reminders color swatches.
  static const List<AppleSwatch> swatches = [
    AppleSwatch(
      key: 'red',
      label: 'Red',
      light: Color(0xFFFF3B30),
      dark: Color(0xFFFF453A),
    ),
    AppleSwatch(
      key: 'orange',
      label: 'Orange',
      light: Color(0xFFFF9500),
      dark: Color(0xFFFF9F0A),
    ),
    AppleSwatch(
      key: 'yellow',
      label: 'Yellow',
      light: Color(0xFFFFCC00),
      dark: Color(0xFFFFD60A),
    ),
    AppleSwatch(
      key: 'green',
      label: 'Green',
      light: Color(0xFF34C759),
      dark: Color(0xFF30D158),
    ),
    AppleSwatch(
      key: 'light_blue',
      label: 'Light Blue',
      light: Color(0xFF5AC8FA),
      dark: Color(0xFF64D2FF),
    ),
    AppleSwatch(
      key: 'blue',
      label: 'Blue',
      light: Color(0xFF007AFF),
      dark: Color(0xFF0A84FF),
    ),
    AppleSwatch(
      key: 'indigo',
      label: 'Indigo',
      light: Color(0xFF5856D6),
      dark: Color(0xFF5E5CE6),
    ),
    AppleSwatch(
      key: 'pink',
      label: 'Pink',
      light: Color(0xFFFF2D55),
      dark: Color(0xFFFF375F),
    ),
    AppleSwatch(
      key: 'purple',
      label: 'Purple',
      light: Color(0xFFAF52DE),
      dark: Color(0xFFBF5AF2),
    ),
    AppleSwatch(
      key: 'brown',
      label: 'Brown',
      light: Color(0xFFA2845E),
      dark: Color(0xFFAC8E68),
    ),
    AppleSwatch(
      key: 'gray',
      label: 'Gray',
      light: Color(0xFF5B6770),
      dark: Color(0xFF7D8590),
    ),
    AppleSwatch(
      key: 'rose',
      label: 'Rose',
      light: Color(0xFFE9749D),
      dark: Color(0xFFF080A8),
    ),
  ];

  static Color swatchColor(String key, bool isDark) {
    final swatch = swatches.firstWhere(
      (s) => s.key == key,
      orElse: () => swatches[5], // Default System Blue
    );
    return swatch.resolve(isDark);
  }
}
