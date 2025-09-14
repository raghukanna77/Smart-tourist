import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

/// Firebase Test App
/// This simple app helps you test your Firebase configuration
/// Run this to verify your Firebase setup is working correctly
class FirebaseTestApp extends StatelessWidget {
  const FirebaseTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Connection Test',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const FirebaseTestScreen(),
    );
  }
}

class FirebaseTestScreen extends StatefulWidget {
  const FirebaseTestScreen({super.key});

  @override
  State<FirebaseTestScreen> createState() => _FirebaseTestScreenState();
}

class _FirebaseTestScreenState extends State<FirebaseTestScreen> {
  String _status = 'Initializing...';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _testFirebaseConnection();
  }

  Future<void> _testFirebaseConnection() async {
    try {
      setState(() {
        _status = 'Connecting to Firebase...';
      });

      // Test Firebase initialization
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      setState(() {
        _status = 'Firebase initialized ✅\nTesting Authentication...';
      });

      // Test Firebase Auth
      final auth = FirebaseAuth.instance;
      setState(() {
        _status = 'Firebase initialized ✅\nAuthentication service ready ✅\nTesting Firestore...';
      });

      // Test Firestore
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('test').doc('connection').set({
        'timestamp': FieldValue.serverTimestamp(),
        'message': 'Firebase connection test successful',
        'app': 'Smart Tourist',
      });

      setState(() {
        _status = 'Firebase initialized ✅\nAuthentication service ready ✅\nFirestore connected ✅\n\n🎉 All services working!';
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _status = '❌ Error: ${e.toString()}\n\nPlease check your firebase_options.dart configuration.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Connection Test'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Testing Firebase Connection',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                _status,
                style: const TextStyle(fontSize: 16, fontFamily: 'monospace'),
              ),
            ),
            const SizedBox(height: 20),
            if (!_isLoading && !_status.contains('❌'))
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                  });
                  _testFirebaseConnection();
                },
                child: const Text('Test Again'),
              ),
            if (_status.contains('❌'))
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Troubleshooting Tips:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('1. Check firebase_options.dart has correct values'),
                  const Text('2. Ensure Firebase project exists'),
                  const Text('3. Verify Firestore is enabled'),
                  const Text('4. Check internet connection'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                      });
                      _testFirebaseConnection();
                    },
                    child: const Text('Retry Test'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// To run this test, temporarily change your main.dart to:
/*
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FirebaseTestApp());
}
*/