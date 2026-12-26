import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/reminders_providers.dart';
import 'screens/home_screen.dart';
import 'theme/apple_palette.dart';
import 'theme/apple_springs.dart';
import 'theme/apple_typography.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(
    const ProviderScope(
      child: AppleRemindersApp(),
    ),
  );
}

class AppleRemindersApp extends ConsumerStatefulWidget {
  const AppleRemindersApp({super.key});

  @override
  ConsumerState<AppleRemindersApp> createState() => _AppleRemindersAppState();
}

class _AppleRemindersAppState extends ConsumerState<AppleRemindersApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(remindersProvider.notifier).initialize());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Sync any reminders marked completed via Android notification action.
      ref.read(remindersProvider.notifier).reloadFromDatabase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? ApplePalette.dark : ApplePalette.light;

    final overlay = SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: const Color(0x00000000),
      systemNavigationBarDividerColor: const Color(0x00000000),
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: CupertinoApp(
        title: 'Reminders',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const AppleScrollBehavior(),
        theme: CupertinoThemeData(
          brightness: brightness,
          primaryColor: palette.blue,
          scaffoldBackgroundColor: palette.groupedCanvas,
          barBackgroundColor: palette.glassBar,
          textTheme: CupertinoTextThemeData(
            textStyle: AppleTypography.body(palette.labelPrimary),
            navLargeTitleTextStyle:
                AppleTypography.largeTitle(palette.labelPrimary),
            navTitleTextStyle: AppleTypography.navTitle(palette.labelPrimary),
            actionTextStyle: AppleTypography.body(palette.blue),
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
