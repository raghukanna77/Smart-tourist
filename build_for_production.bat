@echo off
echo Building Smart Tourist App for Production...

echo.
echo 1. Building Flutter Web App...
flutter clean
flutter pub get
flutter build web --release --web-renderer html

echo.
echo 2. Build completed!
echo.
echo Next steps:
echo - Deploy backend: Upload chatbot folder to Railway/Render
echo - Deploy frontend: Upload build/web folder to Firebase/Netlify
echo.
echo For detailed instructions, see DEPLOYMENT.md

pause