import 'package:flutter/material.dart';

class AppConstants {
  // App Information
  static const String appName = 'Smart Tourist';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Smart Tourist Safety Monitoring & Incident Response System';

  // API Endpoints
  static const String baseUrl = 'https://api.smarttourist.com';
  static const String apiVersion = 'v1';
  
  // Firebase Collections
  static const String touristsCollection = 'tourists';
  static const String sosAlertsCollection = 'sos_alerts';
  static const String efirReportsCollection = 'efir_reports';
  static const String digitalIdsCollection = 'digital_ids';
  static const String locationsCollection = 'locations';
  static const String anomaliesCollection = 'anomalies';
  static const String notificationsCollection = 'notifications';
  static const String feedbackCollection = 'feedback';

  // Shared Preferences Keys
  static const String isFirstTimeKey = 'is_first_time';
  static const String userLanguageKey = 'user_language';
  static const String userThemeKey = 'user_theme';
  static const String isOnboardingCompletedKey = 'onboarding_completed';
  static const String lastLocationKey = 'last_location';
  static const String emergencyContactsKey = 'emergency_contacts';
  static const String notificationSettingsKey = 'notification_settings';
  static const String privacySettingsKey = 'privacy_settings';

  // Location Settings
  static const double defaultLatitude = 28.6139; // New Delhi
  static const double defaultLongitude = 77.2090;
  static const double locationAccuracyThreshold = 50.0; // meters
  static const int locationUpdateInterval = 30; // seconds
  static const double geofenceRadius = 100.0; // meters
  static const int maxLocationHistory = 100;

  // Safety Score Thresholds
  static const int highSafetyThreshold = 80;
  static const int mediumSafetyThreshold = 60;
  static const int lowSafetyThreshold = 40;

  // Emergency Numbers
  static const Map<String, String> emergencyNumbers = {
    'police': '100',
    'fire': '101',
    'ambulance': '108',
    'disaster': '108',
    'women_helpline': '1091',
    'child_helpline': '1098',
    'tourist_helpline': '1363',
    'railway_security': '182',
  };

  // Indian State Codes (for FIR number generation)
  static const Map<String, String> stateCodes = {
    'Andhra Pradesh': 'AP',
    'Arunachal Pradesh': 'AR',
    'Assam': 'AS',
    'Bihar': 'BR',
    'Chhattisgarh': 'CG',
    'Goa': 'GA',
    'Gujarat': 'GJ',
    'Haryana': 'HR',
    'Himachal Pradesh': 'HP',
    'Jammu and Kashmir': 'JK',
    'Jharkhand': 'JH',
    'Karnataka': 'KA',
    'Kerala': 'KL',
    'Madhya Pradesh': 'MP',
    'Maharashtra': 'MH',
    'Manipur': 'MN',
    'Meghalaya': 'ML',
    'Mizoram': 'MZ',
    'Nagaland': 'NL',
    'Odisha': 'OD',
    'Punjab': 'PB',
    'Rajasthan': 'RJ',
    'Sikkim': 'SK',
    'Tamil Nadu': 'TN',
    'Telangana': 'TG',
    'Tripura': 'TR',
    'Uttar Pradesh': 'UP',
    'Uttarakhand': 'UK',
    'West Bengal': 'WB',
    'Delhi': 'DL',
    'Puducherry': 'PY',
    'Chandigarh': 'CH',
    'Dadra and Nagar Haveli': 'DN',
    'Daman and Diu': 'DD',
    'Lakshadweep': 'LD',
    'Andaman and Nicobar Islands': 'AN',
  };

  // File Upload Limits
  static const int maxImageSizeMB = 5;
  static const int maxVideoSizeMB = 50;
  static const int maxDocumentSizeMB = 10;
  static const List<String> allowedImageFormats = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> allowedVideoFormats = ['mp4', 'mov', 'avi'];
  static const List<String> allowedDocumentFormats = ['pdf', 'doc', 'docx'];

  // Animation Durations (in milliseconds)
  static const int shortAnimationDuration = 200;
  static const int mediumAnimationDuration = 300;
  static const int longAnimationDuration = 500;
  static const int splashScreenDuration = 2000;

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultMargin = 8.0;
  static const double defaultBorderRadius = 12.0;
  static const double defaultElevation = 2.0;
  static const double appBarHeight = 56.0;
  static const double bottomNavHeight = 60.0;
  static const double fabSize = 56.0;

  // Map Constants
  static const double defaultZoom = 15.0;
  static const double maxZoom = 20.0;
  static const double minZoom = 5.0;
  static const double mapAnimationDuration = 500.0;

  // QR Code Constants
  static const int qrCodeSize = 200;
  static const String qrCodePrefix = 'SMART_TOURIST_';
  static const Duration qrScanTimeout = Duration(seconds: 30);

  // Notification Constants
  static const String notificationChannelId = 'smart_tourist_notifications';
  static const String notificationChannelName = 'Smart Tourist Notifications';
  static const String emergencyChannelId = 'emergency_notifications';
  static const String emergencyChannelName = 'Emergency Notifications';

  // Validation Constants
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 50;
  static const int minNameLength = 2;
  static const int maxNameLength = 50;
  static const int maxDescriptionLength = 1000;
  static const int minPhoneLength = 10;
  static const int maxPhoneLength = 15;

  // Regular Expressions
  static const String emailRegex = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';
  static const String phoneRegex = r'^\+?[1-9]\d{1,14}$';
  static const String passwordRegex = r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]';
  static const String nameRegex = r'^[a-zA-Z\s]+$';
  static const String passportRegex = r'^[A-Z][0-9]{7}$';

  // Tourist Categories
  static const List<String> touristCategories = [
    'Solo Traveler',
    'Family with Children',
    'Group Tourist',
    'Business Traveler',
    'Adventure Tourist',
    'Cultural Tourist',
    'Medical Tourist',
    'Senior Citizen',
    'Student Tourist',
    'International Tourist',
  ];

  // Interest Categories
  static const List<String> interestCategories = [
    'Historical Sites',
    'Religious Places',
    'Adventure Sports',
    'Nature & Wildlife',
    'Beaches',
    'Mountains',
    'Food & Cuisine',
    'Shopping',
    'Nightlife',
    'Cultural Events',
    'Museums',
    'Photography',
    'Trekking',
    'Water Sports',
    'Spiritual Tourism',
  ];

  // Risk Factors
  static const List<String> riskFactors = [
    'Location Inactivity',
    'Route Deviation',
    'Unsafe Area Entry',
    'Late Night Movement',
    'Isolated Location',
    'Communication Gap',
    'Weather Alert',
    'Travel Advisory',
    'Health Emergency',
    'Document Loss',
  ];

  // Help Resource Types
  static const List<String> helpResourceTypes = [
    'Police Station',
    'Hospital',
    'Fire Station',
    'Tourist Information Center',
    'Embassy/Consulate',
    'ATM',
    'Pharmacy',
    'Gas Station',
    'Restaurant',
    'Hotel',
  ];

  // Anomaly Types
  static const List<String> anomalyTypes = [
    'inactivity',
    'route_deviation',
    'speed_anomaly',
    'location_drop',
    'battery_critical',
    'panic_button',
    'geofence_violation',
    'communication_loss',
    'suspicious_movement',
    'emergency_contact_triggered',
  ];

  // Notification Types
  static const List<String> notificationTypes = [
    'emergency_alert',
    'safety_warning',
    'location_update',
    'efir_status',
    'weather_alert',
    'travel_advisory',
    'reminder',
    'promotional',
    'system_update',
    'security_alert',
  ];

  // Default Settings
  static const Map<String, dynamic> defaultSettings = {
    'enableLocationSharing': true,
    'enableEmergencyAlerts': true,
    'enablePushNotifications': true,
    'enableLocationTracking': true,
    'locationUpdateInterval': 30,
    'enableGeofencing': true,
    'enableAnomalyDetection': true,
    'preferredLanguage': 'en',
    'theme': 'system',
    'enableVoiceCommands': true,
    'enableHapticFeedback': true,
    'emergencyCallOnShake': false,
    'autoShareLocationOnSOS': true,
  };

  // Error Messages
  static const Map<String, String> errorMessages = {
    'network_error': 'Network connection error. Please check your internet connection.',
    'server_error': 'Server error. Please try again later.',
    'invalid_credentials': 'Invalid email or password.',
    'user_not_found': 'User not found. Please check your credentials.',
    'email_already_exists': 'An account with this email already exists.',
    'weak_password': 'Password is too weak. Please choose a stronger password.',
    'invalid_email': 'Please enter a valid email address.',
    'location_permission_denied': 'Location permission is required for this feature.',
    'camera_permission_denied': 'Camera permission is required to scan QR codes.',
    'storage_permission_denied': 'Storage permission is required to save files.',
    'unknown_error': 'An unknown error occurred. Please try again.',
  };

  // Success Messages
  static const Map<String, String> successMessages = {
    'profile_updated': 'Profile updated successfully.',
    'password_changed': 'Password changed successfully.',
    'sos_sent': 'SOS alert sent successfully.',
    'efir_submitted': 'E-FIR submitted successfully.',
    'location_shared': 'Location shared with emergency contacts.',
    'settings_saved': 'Settings saved successfully.',
    'verification_sent': 'Verification email sent.',
    'logout_success': 'Logged out successfully.',
  };

  // URLs
  static const String privacyPolicyUrl = 'https://smarttourist.com/privacy';
  static const String termsOfServiceUrl = 'https://smarttourist.com/terms';
  static const String helpCenterUrl = 'https://smarttourist.com/help';
  static const String contactUsUrl = 'https://smarttourist.com/contact';
  static const String faqUrl = 'https://smarttourist.com/faq';

  // Social Media Links
  static const String facebookUrl = 'https://facebook.com/smarttourist';
  static const String twitterUrl = 'https://twitter.com/smarttourist';
  static const String instagramUrl = 'https://instagram.com/smarttourist';
  static const String linkedinUrl = 'https://linkedin.com/company/smarttourist';

  // App Store Links
  static const String playStoreUrl = 'https://play.google.com/store/apps/details?id=com.smarttourist.app';
  static const String appStoreUrl = 'https://apps.apple.com/app/smart-tourist/id123456789';

  // Debug Settings
  static const bool enableDebugMode = true;
  static const bool enableAnalytics = true;
  static const bool enableCrashReporting = true;
  static const bool enablePerformanceMonitoring = true;
}

class AppColors {
  static const Color primaryColor = Color(0xFF2196F3);
  static const Color secondaryColor = Color(0xFF03DAC6);
  static const Color accentColor = Color(0xFFFF9800);
  static const Color backgroundColor = Color(0xFFF5F5F5);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color dangerColor = Color(0xFFE53E3E);
  static const Color warningColor = Color(0xFFFF9800);
  static const Color successColor = Color(0xFF38A169);
  static const Color infoColor = Color(0xFF3182CE);
  
  // Status colors for E-FIR
  static const Color pendingColor = Color(0xFFFF9800);
  static const Color inProgressColor = Color(0xFF2196F3);
  static const Color resolvedColor = Color(0xFF4CAF50);
  static const Color closedColor = Color(0xFF9E9E9E);
  
  // Risk level colors
  static const Color lowRiskColor = Color(0xFF4CAF50);
  static const Color mediumRiskColor = Color(0xFFFF9800);
  static const Color highRiskColor = Color(0xFFF44336);
  static const Color criticalRiskColor = Color(0xFF9C27B0);
}
