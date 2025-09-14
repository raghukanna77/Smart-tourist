import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:math';

class AuthService extends ChangeNotifier {
  String? _userType;
  String? get userType => _userType;
  void setUserType(String type) {
    _userType = type;
    notifyListeners();
  }
  // Simulated user database (in a real app, this would be a backend service)
  static final Map<String, Map<String, dynamic>> _users = {};
  
  String? _userId;
  String? _userEmail;
  String? _userName;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _currentUserData;

  // Getters
  String? get userId => _userId;
  String? get userEmail => _userEmail;
  String? get userName => _userName;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _userId != null;
  Map<String, dynamic>? get currentUserData => _currentUserData;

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

  // Generate unique user ID
  String _generateUserId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999);
    return 'ST${timestamp.toString().substring(8)}$random';
  }

  // Validate email format
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Register new user
  Future<bool> registerUser({
    required String email,
    required String password,
    required String name,
    required String phone,
    String? emergencyContact,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      // Simulate network delay
      await Future.delayed(Duration(seconds: 1));

      // Validate inputs
      if (!_isValidEmail(email)) {
        _setError('Please enter a valid email address');
        return false;
      }

      if (password.length < 6) {
        _setError('Password must be at least 6 characters long');
        return false;
      }

      if (name.trim().length < 2) {
        _setError('Please enter a valid name');
        return false;
      }

      // Check if user already exists
      if (_users.containsKey(email.toLowerCase())) {
        _setError('An account with this email already exists');
        return false;
      }

      // Generate new user ID
      final newUserId = _generateUserId();

      // Create user data
      final userData = {
        'id': newUserId,
        'email': email.toLowerCase(),
        'name': name.trim(),
        'phone': phone,
        'emergencyContact': emergencyContact,
        'createdAt': DateTime.now().toIso8601String(),
        'safetyScore': 100,
        'totalIncidents': 0,
        'emergencyAlerts': 0,
        'isActive': true,
        'profileImage': null,
        'location': 'Unknown',
        'verificationStatus': 'pending',
      };

      // Store user (in real app, this would be sent to backend)
      _users[email.toLowerCase()] = userData;

      // Set current user
      _userId = newUserId;
      _userEmail = email.toLowerCase();
      _userName = name.trim();
      _currentUserData = Map.from(userData);

      if (kDebugMode) {
        print('User registered successfully: $newUserId');
        print('Total users: ${_users.length}');
      }

      return true;
    } catch (e) {
      _setError('Registration failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign in user
  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      // Simulate network delay
      await Future.delayed(Duration(seconds: 1));

      // Demo credentials
      if (email.toLowerCase() == 'demo@tourist.com' || 
          email.toLowerCase() == 'ram' || 
          email.toLowerCase() == 'kannan') {
        if (password == 'demo123' || password == 'pass') {
          _userId = 'DEMO_USER_001';
          _userEmail = 'demo@tourist.com';
          _userName = 'Demo Tourist';
          _currentUserData = {
            'id': 'DEMO_USER_001',
            'email': 'demo@tourist.com',
            'name': 'Demo Tourist',
            'phone': '+1234567890',
            'emergencyContact': '+0987654321',
            'createdAt': DateTime.now().subtract(Duration(days: 30)).toIso8601String(),
            'safetyScore': 85,
            'totalIncidents': 2,
            'emergencyAlerts': 1,
            'isActive': true,
            'location': 'Tourist District',
            'verificationStatus': 'verified',
          };
          return true;
        }
      }

      // Check user exists
      final userData = _users[email.toLowerCase()];
      if (userData == null) {
        _setError('No account found with this email');
        return false;
      }

      // In a real app, you would hash and compare passwords
      // For demo purposes, we'll assume password is correct
      _userId = userData['id'];
      _userEmail = userData['email'];
      _userName = userData['name'];
      _currentUserData = Map.from(userData);

      return true;
    } catch (e) {
      _setError('Login failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign out user
  Future<void> signOut() async {
    _userId = null;
    _userEmail = null;
    _userName = null;
    _currentUserData = null;
    _errorMessage = null;
    notifyListeners();
  }

  // Update user profile
  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? emergencyContact,
  }) async {
    if (_currentUserData == null || _userEmail == null) return false;

    try {
      _setLoading(true);
      
      // Update local data
      if (name != null) {
        _currentUserData!['name'] = name;
        _userName = name;
      }
      if (phone != null) {
        _currentUserData!['phone'] = phone;
      }
      if (emergencyContact != null) {
        _currentUserData!['emergencyContact'] = emergencyContact;
      }

      // Update in storage
      _users[_userEmail!] = _currentUserData!;

      notifyListeners();
      return true;
    } catch (e) {
      _setError('Profile update failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Reset password (demo implementation)
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _setError(null);

      await Future.delayed(Duration(seconds: 1));

      if (!_isValidEmail(email)) {
        _setError('Please enter a valid email address');
        return false;
      }

      // In a real app, this would send a reset email
      _setError(null);
      return true;
    } catch (e) {
      _setError('Password reset failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Get all registered users (for admin purposes)
  List<Map<String, dynamic>> getAllUsers() {
    return _users.values.toList();
  }

  // Update safety score
  void updateSafetyScore(int newScore) {
    if (_currentUserData != null) {
      _currentUserData!['safetyScore'] = newScore;
      _users[_userEmail!] = _currentUserData!;
      notifyListeners();
    }
  }

  // Increment incident count
  void recordIncident() {
    if (_currentUserData != null) {
      _currentUserData!['totalIncidents'] = (_currentUserData!['totalIncidents'] ?? 0) + 1;
      _users[_userEmail!] = _currentUserData!;
      notifyListeners();
    }
  }

  // Record emergency alert
  void recordEmergencyAlert() {
    if (_currentUserData != null) {
      _currentUserData!['emergencyAlerts'] = (_currentUserData!['emergencyAlerts'] ?? 0) + 1;
      _users[_userEmail!] = _currentUserData!;
      notifyListeners();
    }
  }
}
