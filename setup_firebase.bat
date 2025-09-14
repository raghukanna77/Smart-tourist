@echo off
echo.
echo ========================================
echo   SMART TOURIST FIREBASE SETUP
echo ========================================
echo.
echo Follow these steps to set up Firebase:
echo.
echo 1. Go to: https://console.firebase.google.com/
echo 2. Click "Add project"
echo 3. Project name: smart-tourist-demo
echo 4. Disable Google Analytics (for simplicity)
echo 5. Click "Create project"
echo.
echo After creating the project:
echo.
echo AUTHENTICATION:
echo - Go to Authentication ^> Sign-in method
echo - Enable Email/Password
echo - Enable Anonymous (for testing)
echo.
echo FIRESTORE DATABASE:
echo - Go to Firestore Database ^> Create database
echo - Choose "Start in test mode"
echo - Select your preferred location
echo.
echo STORAGE:
echo - Go to Storage ^> Get started
echo - Choose "Start in test mode"
echo.
echo WEB APP:
echo - Click the Web icon (^<^/^>)
echo - App nickname: Smart Tourist Web
echo - Register app
echo - Copy the config object
echo.
echo UPDATE CONFIGURATION:
echo - Open lib/firebase_options.dart
echo - Replace placeholder values with your config
echo.
echo TEST THE SETUP:
echo - Run: flutter clean
echo - Run: flutter pub get
echo - Run: flutter run -d chrome
echo.
echo ========================================
echo   READY TO START!
echo ========================================
echo.
pause