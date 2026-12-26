import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'data/preferences_store.dart';
import 'screens/today_screen.dart';
import 'state/daily_tasks_controller.dart';
import 'theme/ios_palette.dart';
import 'theme/ios_springs.dart';
import 'theme/ios_typography.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable edge-to-edge transparent system bars on Android so iOS frosted glass
  // and OLED black backgrounds bleed smoothly behind status/navigation Chrome.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final controller = DailyTasksController();
  await controller.initialize();

  runApp(DailyFocusApp(controller: controller));
}

class DailyFocusApp extends StatelessWidget {
  const DailyFocusApp({
    super.key,
    required this.controller,
  });

  final DailyTasksController controller;

  Brightness _resolveBrightness(
    AppThemePreference preference,
    Brightness platformBrightness,
  ) {
    return switch (preference) {
      AppThemePreference.system => platformBrightness,
      AppThemePreference.light => Brightness.light,
      AppThemePreference.dark => Brightness.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final brightness = _resolveBrightness(
          controller.themePreference,
          platformBrightness,
        );
        final isDark = brightness == Brightness.dark;
        final palette = isDark ? IosPalette.dark : IosPalette.light;

        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: const Color(0x00000000),
          statusBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: const Color(0x00000000),
          systemNavigationBarDividerColor: const Color(0x00000000),
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: CupertinoApp(
            title: 'Today',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const IosScrollBehavior(),
            theme: CupertinoThemeData(
              brightness: brightness,
              primaryColor: palette.accent,
              scaffoldBackgroundColor: palette.groupedBackground,
              barBackgroundColor: palette.navBarGlass,
              textTheme: CupertinoTextThemeData(
                textStyle: IosTypography.taskBody(palette.labelPrimary),
                navLargeTitleTextStyle:
                    IosTypography.largeTitle(palette.labelPrimary),
                navTitleTextStyle: IosTypography.navTitle(palette.labelPrimary),
                actionTextStyle: IosTypography.navTitle(palette.accent),
              ),
            ),
            home: TodayScreen(controller: controller),
          ),
        );
      },
    );
  }
}
