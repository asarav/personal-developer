import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'utils/themes.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_setup_screen.dart';
import 'screens/blueprint_setup_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/sync_history_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/goals_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize sqflite for desktop platforms
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neural Link Architect',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/auth': (context) => const AuthSetupScreen(),
        '/blueprint-setup': (context) => const BlueprintSetupScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/sync': (context) => const SyncScreen(),
        '/stats': (context) => const StatsScreen(),
        '/sync-history': (context) => const SyncHistoryScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/goals': (context) => const GoalsScreen(),
      },
    );
  }
}
