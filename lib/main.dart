import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/theme/app_theme.dart';
import 'data/models/posture_session_model.dart';
import 'data/models/settings_model.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/screens/camera/camera_screen.dart';
import 'presentation/screens/main_shell.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register Adapters
  Hive.registerAdapter(PostureSessionModelAdapter());
  Hive.registerAdapter(SettingsModelAdapter());
  
  runApp(
    const ProviderScope(
      child: AlignMateApp(),
    ),
  );
}

class AlignMateApp extends ConsumerWidget {
  const AlignMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'AlignMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      initialRoute: '/onboarding',
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/shell': (context) => const MainShell(),
        '/camera': (context) => const CameraScreen(),
      },
    );
  }
}
