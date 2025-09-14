// FIREBASE SETUP INSTRUCTIONS FOR SMART TOURIST APP
// ================================================

/*
STEP 1: Create New Firebase Project
1. Go to https://console.firebase.google.com/
2. Click "Add project"
3. Name: "smart-tourist-demo" (or preferred name)
4. Disable Google Analytics (for simplicity)
5. Click "Create project"

STEP 2: Enable Services
Authentication:
- Go to Authentication → Sign-in method
- Enable "Email/Password"
- Enable "Anonymous" (for testing)

Firestore Database:
- Go to Firestore Database → Create database
- Choose "Start in test mode"
- Select preferred location

Storage:
- Go to Storage → Get started
- Choose "Start in test mode"

STEP 3: Add Web App
1. Click Web icon (</>)
2. App nickname: "Smart Tourist Web"
3. Register app
4. Copy the config object

STEP 4: Update firebase_options.dart
Replace the values in lib/firebase_options.dart with your new config:

static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'YOUR_API_KEY',                    // From Firebase config
  appId: 'YOUR_APP_ID',                      // From Firebase config  
  messagingSenderId: 'YOUR_MESSAGING_ID',    // From Firebase config
  projectId: 'YOUR_PROJECT_ID',              // From Firebase config
  authDomain: 'YOUR_AUTH_DOMAIN',            // Usually: project-id.firebaseapp.com
  storageBucket: 'YOUR_STORAGE_BUCKET',      // Usually: project-id.appspot.com
);

STEP 5: Firestore Security Rules (Optional)
For development, you can use these rules in Firestore → Rules:

rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write access for authenticated users
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
    
    // Allow read access to public data
    match /public/{document=**} {
      allow read: if true;
    }
  }
}

STEP 6: Storage Security Rules (Optional)
For development, you can use these rules in Storage → Rules:

rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}

STEP 7: Test the Setup
After updating firebase_options.dart:
1. Save the file
2. Run: flutter clean
3. Run: flutter pub get
4. Run: flutter run -d chrome
5. Test login and registration
*/

// Example of what your firebase_options.dart should look like:
/*
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
    appId: '1:123456789:web:abcdefghijklmnop',
    messagingSenderId: '123456789',
    projectId: 'smart-tourist-demo',
    authDomain: 'smart-tourist-demo.firebaseapp.com',
    storageBucket: 'smart-tourist-demo.appspot.com',
  );

  // Add other platforms if needed (android, ios, etc.)
}
*/