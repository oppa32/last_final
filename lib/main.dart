import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/hive_registry.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart'; // Import the new Splash Screen

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveRegistry.init();

  runApp(
    const ProviderScope(child: MyApp()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NavalBiz Tracker',
      theme: AppTheme.lightTheme, // Use our new Modern Theme
      home: const SplashScreen(), // Start with Splash Screen!
      debugShowCheckedModeBanner: false,
    );
  }
}
