import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'package:safetrip/theme/theme_controller.dart';
import 'utils/error_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorHandler.install();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final themeController = ThemeController(StorageService());
  await themeController.load();

  runZonedGuarded(() {
    runApp(SafeTripApp(themeController: themeController));
  }, (error, stack) {
    debugPrint('Erro isolado: $error\n$stack');
  });
}

class SafeTripApp extends StatelessWidget {
  const SafeTripApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ThemeControllerScope(
      controller: themeController,
      child: AnimatedBuilder(
        animation: themeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'SafeTrip',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeController.mode,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
