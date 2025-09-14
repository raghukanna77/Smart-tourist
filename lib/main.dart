import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth/enhanced_login_screen.dart';
import 'screens/dashboard/simplified_tourist_dashboard.dart';
import 'screens/police_dashboard_screen.dart';
import 'screens/forms/efir_form_page.dart';
import 'screens/map/police_map_screen.dart';
import 'screens/map/tourist_map_screen.dart';
import 'theme/app_theme.dart';
import 'providers/theme_provider.dart';
import 'services/tourist_service.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(create: (context) => TouristService()),
        ChangeNotifierProvider(create: (context) => AuthService()),
      ],
      child: const SmartTouristApp(),
    ),
  );
}

class SmartTouristApp extends StatelessWidget {
  const SmartTouristApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(

          title: 'Smart Tourist Safety System',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const EnhancedLoginScreen(),
          routes: {
            '/login': (context) => const EnhancedLoginScreen(),
            '/tourist-dashboard': (context) => const TouristDashboard(),
            '/police-dashboard': (context) => const PoliceDashboardScreen(),
            '/dashboard': (context) => const TouristDashboard(), // Fallback route
            '/efir-form': (context) => const EFIRFormPage(),
            '/police-map': (context) => const PoliceMapScreen(),
            '/tourist-map': (context) => const TouristMapScreen(),
          },
        );
      },
    );
  }
}