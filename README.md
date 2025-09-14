# Smart Tourist Safety Monitoring & Incident Response System

A comprehensive Flutter + Firebase application designed to ensure tourist safety and provide emergency response capabilities.

## 🚀 Features

### Core Features
- **Digital Tourist ID**: KYC registration with QR code generation and verification
- **Emergency SOS**: One-tap panic alerts with live GPS tracking and FCM notifications
- **E-FIR Module**: Digital FIR submission with unique ID generation and status tracking
- **AI-Based Anomaly Detection**: Rule-based detection for inactivity, route deviation, and location drops
- **Multilingual Support**: UI in English + 10 Indian languages with voice/text emergency access

### Optional Innovations
- **Verified Local Marketplace**: Safe taxis, guides, and restaurants
- **Gamification & Loyalty**: Points, badges, and rewards system
- **Tourist Community Wall**: Photo/video sharing with Firebase Storage
- **Chatbot Integration**: AI assistance for tourists
- **IoT Smart Band Simulation**: Wearable device integration

## 🏗️ Tech Stack

- **Frontend**: Flutter (Dart)
- **Backend**: Firebase (Auth, Firestore, Storage, Cloud Functions, FCM)
- **Maps**: Google Maps SDK with geo-fencing
- **Localization**: flutter_localizations
- **State Management**: Provider
- **Authentication**: Firebase Auth
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Notifications**: Firebase Cloud Messaging

## 📱 App Architecture

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── tourist.dart         # Tourist profile model
│   ├── sos_alert.dart       # SOS alert model
│   ├── efir_report.dart     # E-FIR report model
│   └── digital_id.dart      # Digital ID model
├── services/                 # Business logic services
│   ├── auth_service.dart    # Authentication service
│   ├── firebase_service.dart # Firebase operations
│   ├── location_service.dart # GPS and geofencing
│   ├── sos_service.dart     # SOS alert handling
│   └── translation_service.dart # Multi-language support
├── screens/                  # UI screens
│   ├── auth/                # Authentication screens
│   ├── home/                # Home dashboard
│   ├── map/                 # Map and location
│   ├── sos/                 # Emergency SOS
│   ├── efir/                # E-FIR reporting
│   ├── profile/             # User profile
│   ├── qr/                  # QR scanner/display
│   └── settings/            # App settings
├── widgets/                  # Reusable UI components
│   ├── custom_button.dart   # Custom buttons
│   └── custom_text_field.dart # Custom input fields
├── utils/                    # Utilities and constants
│   ├── app_theme.dart       # App styling
│   ├── app_routes.dart      # Navigation routes
│   └── constants.dart       # App constants
└── generated/               # Generated files
    └── l10n.dart           # Localization
```

## 🛠️ Setup Instructions

### Prerequisites
- Flutter SDK (>=3.10.0)
- Dart SDK (>=3.0.0)
- Firebase Project setup
- Google Maps API key
- Android Studio / VS Code

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd smart_tourist
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup**
   - Create a new Firebase project
   - Enable Authentication, Firestore, Storage, and Cloud Messaging
   - Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
   - Place them in their respective platform folders
   - Update `lib/firebase_options.dart` with your Firebase config

4. **Google Maps Setup**
   - Get Google Maps API key from Google Cloud Console
   - Add the API key to:
     - `android/app/src/main/AndroidManifest.xml`
     - `ios/Runner/AppDelegate.swift`

5. **Configure Firebase Security Rules**
   
   **Firestore Rules:**
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       // Users can read/write their own tourist profile
       match /tourists/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
       
       // SOS alerts - authenticated users can create, authorities can read/update
       match /sos_alerts/{alertId} {
         allow create: if request.auth != null;
         allow read, update: if request.auth != null;
       }
       
       // E-FIR reports - similar to SOS alerts
       match /efir_reports/{reportId} {
         allow create: if request.auth != null;
         allow read, update: if request.auth != null;
       }
       
       // Digital IDs - read access for verification
       match /digital_ids/{idDoc} {
         allow read: if request.auth != null;
         allow write: if request.auth != null && 
           request.auth.uid == resource.data.touristId;
       }
     }
   }
   ```

   **Storage Rules:**
   ```javascript
   rules_version = '2';
   service firebase.storage {
     match /b/{bucket}/o {
       match /tourists/{userId}/{allPaths=**} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
       
       match /evidence/{allPaths=**} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

6. **Run the app**
   ```bash
   flutter run
   ```

## 🌐 Supported Languages

- English (en)
- Hindi (hi) - हिंदी
- Tamil (ta) - தமிழ்
- Telugu (te) - తెలుగు
- Kannada (kn) - ಕನ್ನಡ
- Malayalam (ml) - മലയാളം
- Gujarati (gu) - ગુજરાતી
- Marathi (mr) - मराठी
- Bengali (bn) - বাংলা
- Punjabi (pa) - ਪੰਜਾਬੀ
- Odia (or) - ଓଡ଼ିଆ

## 📋 Key Features Implementation

### 1. Digital Tourist ID
- KYC registration with document verification
- QR code generation using tourist data
- Encrypted data storage in Firestore
- QR scanner for verification by authorities

### 2. Emergency SOS System
- One-tap emergency button
- Real-time GPS location capture
- Automatic notification to emergency contacts
- Push notifications via FCM
- Live location sharing

### 3. E-FIR Module
- Digital incident reporting
- Automatic FIR number generation
- Photo/video evidence upload
- Real-time status tracking
- Authority assignment system

### 4. Safety Monitoring
- AI-based anomaly detection
- Geofencing alerts
- Inactivity monitoring
- Route deviation detection
- Safety score calculation

## 🔒 Security Features

- Firebase Authentication for secure login
- Encrypted data storage
- Secure API endpoints
- Data validation and sanitization
- Role-based access control
- Privacy controls for location sharing

## 📊 Emergency Numbers Integration

The app includes quick access to Indian emergency services:
- Police: 100
- Fire: 101
- Ambulance: 108
- Women Helpline: 1091
- Child Helpline: 1098
- Tourist Helpline: 1363

## 🎯 Usage Scenarios

1. **Tourist Registration**: Complete KYC with emergency contacts
2. **Emergency Situation**: One-tap SOS with automatic location sharing
3. **Incident Reporting**: Digital FIR filing with evidence upload
4. **ID Verification**: QR code scanning by authorities
5. **Safety Monitoring**: Real-time location tracking with anomaly detection

## 🚀 Future Enhancements

- IoT wearable device integration
- Voice command support
- Offline functionality
- Advanced AI analytics
- Integration with local police systems
- Real-time chat with authorities
- Video calling for emergencies

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support and queries:
- Email: support@smarttourist.com
- Emergency Helpline: 1363
- GitHub Issues: Create an issue in this repository

## 🏆 Hackathon Notes

This project is designed for hackathon demonstrations with:
- Clean, modular code architecture
- Comprehensive commenting
- Scalable Firebase backend
- Multi-language support
- Emergency-focused UX/UI
- Real-world applicability
- Social impact potential

The app addresses critical tourist safety challenges in India and can be extended to other countries with similar needs.
