import 'package:flutter/material.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/map/map_screen.dart';
import '../screens/sos/sos_screen.dart';
import '../screens/efir/efir_screen.dart';
import '../screens/efir/efir_form_screen.dart' as efir_form;
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart' as edit_profile;
import '../screens/qr/qr_scanner_screen.dart';
import '../screens/qr/qr_display_screen.dart' as qr_display;
import '../screens/settings/settings_screen.dart';
import '../screens/settings/language_selection_screen.dart' as language;
import '../screens/emergency/emergency_contacts_screen.dart';
import '../screens/itinerary/itinerary_screen.dart';

class AppRoutes {
  // Route names
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String map = '/map';
  static const String sos = '/sos';
  static const String efir = '/efir';
  static const String efirForm = '/efir-form';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String qrScanner = '/qr-scanner';
  static const String qrDisplay = '/qr-display';
  static const String settings = '/settings';
  static const String languageSelection = '/language-selection';
  static const String emergencyContacts = '/emergency-contacts';
  static const String itinerary = '/itinerary';

  // Generate routes
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );

      case onboarding:
        return MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
          settings: settings,
        );

      case login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case register:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );

      case forgotPassword:
        return MaterialPageRoute(
          builder: (_) => const ForgotPasswordScreen(),
          settings: settings,
        );

      case home:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );

      case map:
        return MaterialPageRoute(
          builder: (_) => const MapScreen(),
          settings: settings,
        );

      case sos:
        return MaterialPageRoute(
          builder: (_) => const SOSScreen(),
          settings: settings,
        );

      case efir:
        return MaterialPageRoute(
          builder: (_) => const EFIRScreen(),
          settings: settings,
        );

      case efirForm:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => efir_form.EFIRFormScreen(
            reportType: args?['reportType'],
            initialData: args?['initialData'],
          ),
          settings: settings,
        );

      case profile:
        return MaterialPageRoute(
          builder: (_) => const ProfileScreen(),
          settings: settings,
        );

      case editProfile:
        return MaterialPageRoute(
          builder: (_) => const edit_profile.EditProfileScreen(),
          settings: settings,
        );

      case qrScanner:
        return MaterialPageRoute(
          builder: (_) => const QRScannerScreen(),
          settings: settings,
        );

      case qrDisplay:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => qr_display.QRDisplayScreen(
            touristId: args?['touristId'] ?? '',
            qrData: args?['qrData'] ?? '',
          ),
          settings: settings,
        );

      case AppRoutes.settings:
        return MaterialPageRoute(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );

      case languageSelection:
        return MaterialPageRoute(
          builder: (_) => const language.LanguageSelectionScreen(),
          settings: settings,
        );

      case emergencyContacts:
        return MaterialPageRoute(
          builder: (_) => const EmergencyContactsScreen(),
          settings: settings,
        );

      case itinerary:
        return MaterialPageRoute(
          builder: (_) => const ItineraryScreen(),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const NotFoundScreen(),
          settings: settings,
        );
    }
  }

  // Navigate with arguments
  static Future<void> navigateTo(
    BuildContext context,
    String routeName, {
    Map<String, dynamic>? arguments,
    bool replace = false,
    bool clearStack = false,
  }) async {
    if (clearStack) {
      await Navigator.of(context).pushNamedAndRemoveUntil(
        routeName,
        (route) => false,
        arguments: arguments,
      );
    } else if (replace) {
      await Navigator.of(context).pushReplacementNamed(
        routeName,
        arguments: arguments,
      );
    } else {
      await Navigator.of(context).pushNamed(
        routeName,
        arguments: arguments,
      );
    }
  }

  // Navigate back
  static void navigateBack(BuildContext context, [dynamic result]) {
    Navigator.of(context).pop(result);
  }

  // Navigate to home and clear stack
  static Future<void> navigateToHome(BuildContext context) async {
    await navigateTo(context, home, clearStack: true);
  }

  // Navigate to login and clear stack
  static Future<void> navigateToLogin(BuildContext context) async {
    await navigateTo(context, login, clearStack: true);
  }

  // Emergency navigation - direct to SOS
  static Future<void> navigateToEmergency(BuildContext context) async {
    await navigateTo(context, sos, clearStack: false);
  }

  // Check if current route matches
  static bool isCurrentRoute(BuildContext context, String routeName) {
    return ModalRoute.of(context)?.settings.name == routeName;
  }

  // Get current route name
  static String? getCurrentRoute(BuildContext context) {
    return ModalRoute.of(context)?.settings.name;
  }

  // Navigate with slide transition
  static Future<void> navigateWithSlideTransition(
    BuildContext context,
    Widget destination, {
    SlideDirection direction = SlideDirection.right,
  }) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          Offset begin;
          switch (direction) {
            case SlideDirection.right:
              begin = const Offset(1.0, 0.0);
              break;
            case SlideDirection.left:
              begin = const Offset(-1.0, 0.0);
              break;
            case SlideDirection.up:
              begin = const Offset(0.0, 1.0);
              break;
            case SlideDirection.down:
              begin = const Offset(0.0, -1.0);
              break;
          }
          
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  // Navigate with fade transition
  static Future<void> navigateWithFadeTransition(
    BuildContext context,
    Widget destination,
  ) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}

// Slide direction enum
enum SlideDirection { right, left, up, down }

// Not found screen
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Page Not Found'),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              '404',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Page Not Found',
              style: TextStyle(
                fontSize: 24,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'The page you are looking for does not exist.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
