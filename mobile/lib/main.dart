import 'package:flutter/material.dart';
import 'core/config/app_config.dart';
import 'core/services/app_services.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/auth/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final services = AppServices();

  runApp(ScaleverseStudioApp(services: services));
}

class ScaleverseStudioApp extends StatelessWidget {
  final AppServices services;

  const ScaleverseStudioApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: SplashScreen(services: services),
    );
  }
}
