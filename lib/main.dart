import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/local_database.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_provider.dart';
import 'views/auth/login_screen.dart';
import 'views/lots/lot_list_screen.dart';
import 'views/developer/developer_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite Local Storage (Windows Desktop & Android)
  try {
    await LocalDatabase.database;
  } catch (e) {
    debugPrint('Local Database init notice: $e');
  }

  runApp(
    const ProviderScope(
      child: HuidPrintApp(),
    ),
  );
}

class HuidPrintApp extends ConsumerWidget {
  const HuidPrintApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    Widget homeScreen;
    if (!authState.isAuthenticated) {
      homeScreen = const LoginScreen();
    } else if (authState.isDeveloper) {
      homeScreen = const DeveloperDashboardScreen();
    } else {
      homeScreen = const LotListScreen();
    }

    return MaterialApp(
      title: '${AppBranding.appName} - ${AppBranding.ownerName}',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: homeScreen,
    );
  }
}
