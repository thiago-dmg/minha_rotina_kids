import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/env_platform_io.dart'
    if (dart.library.html) 'core/config/env_platform_stub.dart' as env_platform;
import 'core/config/initial_route.dart';
import 'core/constants/app_routes.dart';
import 'core/navigation/app_router.dart';
import 'core/state/theme_mode_notifier.dart';
import 'core/theme/app_theme.dart';
import 'core/network/http_overrides_stub.dart'
    if (dart.library.io) 'core/network/http_overrides_io.dart' as http_overrides;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  http_overrides.initHttpOverrides();
  await env_platform.initApiBaseUrlForDevice();
  await initThemeMode();
  runApp(const MinhaRotinaKidsApp());
}

class MinhaRotinaKidsApp extends StatelessWidget {
  const MinhaRotinaKidsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, themeMode, _) => MaterialApp(
        title: 'Minha Rotina Kids',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [
          Locale('pt', 'BR'),
          Locale('en'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: getInitialRouteFromPlatform(),
        onGenerateRoute: AppRouter.onGenerateRoute,
        navigatorObservers: [AppRouter.routeObserver],
        builder: (context, child) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
