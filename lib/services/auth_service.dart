import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _userId;
  String? _userEmail;
  String? _userType;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  String? get userId => _userId;
  String? get userEmail => _userEmail;
  String? get userType => _userType;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _userId != null;
  User? get currentUser => _auth.currentUser;

  // Stream to listen to auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Initialize auth state
  Future<void> initializeAuth() async {
    final user = _auth.currentUser;
    if (user != null) {
      _userId = user.uid;
      _userEmail = user.email;
      notifyListeners();
    }
  }

  // Register with email and password
  Future<bool> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Update display name
        await userCredential.user!.updateDisplayName(name);

        // Create user document in Firestore
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'email': email,
          'name': name,
          'createdAt': FieldValue.serverTimestamp(),
          'isEmailVerified': false,
          'emergencyCount': 0,
        });

        _userId = userCredential.user!.uid;
        _userEmail = email;
        return true;
      }
      return false;
    } catch (e) {
      _setError('Registration failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign in with email and password
  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        _userId = userCredential.user!.uid;
        _userEmail = email;
        return true;
      }
      return false;
    } catch (e) {
      _setError('Sign in failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Demo login (for testing purposes)
  Future<bool> demoLogin() async {
    try {
      _setLoading(true);
      _setError(null);

      // Use demo credentials
      const demoEmail = 'ram@example.com';
      const demoPassword = 'pass123';

      try {
        // Try to sign in first
        final userCredential = await _auth.signInWithEmailAndPassword(
          email: demoEmail,
          password: demoPassword,
        );
        
        _userId = userCredential.user!.uid;
        _userEmail = demoEmail;
        return true;
      } catch (e) {
        // If sign in fails, create the demo account
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: demoEmail,
          password: demoPassword,
        );

        if (userCredential.user != null) {
          // Create user document
          await _firestore.collection('users').doc(userCredential.user!.uid).set({
            'uid': userCredential.user!.uid,
            'email': demoEmail,
            'name': 'Demo User',
            'createdAt': FieldValue.serverTimestamp(),
            'isEmailVerified': false,
            'emergencyCount': 0,
          });

          _userId = userCredential.user!.uid;
          _userEmail = demoEmail;
          return true;
        }
        return false;
      }
    } catch (e) {
      _setError('Demo login failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _userId = null;
      _userEmail = null;
      notifyListeners();
    } catch (e) {
      _setError('Error signing out. Please try again.');
    }
  }

  // Send email verification
  Future<bool> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
      return true;
    } catch (e) {
      _setError('Error sending verification email.');
      return false;
    }
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _setError(null);
      await _auth.sendPasswordResetEmail(email: email);
      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Password reset failed: ${e.toString()}');
      return false;
    }
  }

  // Update password
  Future<bool> updatePassword(String newPassword) async {
    try {
      if (_userId != null) {
        await _auth.currentUser?.updatePassword(newPassword);
        return true;
      }
      return false;
    } catch (e) {
      _setError('Error updating password.');
      return false;
    }
  }

  // Update profile
  Future<bool> updateProfile({String? name, String? email}) async {
    try {
      if (_userId != null) {
        if (name != null) {
          await _auth.currentUser?.updateDisplayName(name);
        }
        if (email != null) {
          await _auth.currentUser?.updateEmail(email);
          _userEmail = email;
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError('Error updating profile.');
      return false;
    }
  }

  // Delete account
  Future<bool> deleteAccount() async {
    try {
      if (_userId != null) {
        await _firestore.collection('users').doc(_userId!).delete();
        await _auth.currentUser?.delete();
        _userId = null;
        _userEmail = null;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError('Error deleting account.');
      return false;
    }
  }

  // Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      if (_userId != null) {
        final doc = await _firestore.collection('users').doc(_userId!).get();
        return doc.data();
      }
      return null;
    } catch (e) {
      _setError('Error fetching user data.');
      return null;
    }
  }

  // Get demo token for testing
  Future<String?> getDemoToken() async {
    await initializeAuth();
    
    if (_userId != null) {
      return 'demo_token_$_userId';
    }
    return null;
  }

  // Set user type
  void setUserType(String type) {
    _userType = type;
    notifyListeners();
  }
}
