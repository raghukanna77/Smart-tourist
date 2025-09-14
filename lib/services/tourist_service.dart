import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:io';
import '../models/tourist.dart';

class TouristService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Tourist? _currentTourist;
  Tourist? get currentTourist => _currentTourist;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _error = '';
  String get error => _error;

  // Register new tourist with KYC
  Future<bool> registerTourist({
    required Tourist tourist,
    File? profileImage,
  }) async {
    try {
      _setLoading(true);
      _setError('');

      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      String profileImageUrl = '';
      
      // Upload profile image if provided
      if (profileImage != null) {
        profileImageUrl = await _uploadProfileImage(user.uid, profileImage);
      }

      // Generate QR code data
      final qrCodeData = _generateQRCodeData(user.uid, tourist);

      // Create tourist document with user ID
      final touristWithId = Tourist(
        id: user.uid,
        name: tourist.name,
        email: tourist.email,
        phoneNumber: tourist.phoneNumber,
        nationality: tourist.nationality,
        passportNumber: tourist.passportNumber,
        dateOfBirth: tourist.dateOfBirth,
        profileImageUrl: profileImageUrl,
        qrCodeData: qrCodeData,
        emergencyContacts: tourist.emergencyContacts,
        itinerary: tourist.itinerary,
        preferences: tourist.preferences,
        createdAt: tourist.createdAt,
        updatedAt: DateTime.now(),
        isVerified: false, // Will be verified by authorities
        safetyScore: tourist.safetyScore,
      );

      // Save to Firestore
      await _firestore
          .collection('tourists')
          .doc(user.uid)
          .set(touristWithId.toMap());

      // Create verification request for authorities
      await _createVerificationRequest(touristWithId);

      _currentTourist = touristWithId;
      notifyListeners();

      return true;
    } catch (e) {
      _setError('Registration failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Load current tourist data
  Future<void> loadCurrentTourist() async {
    try {
      _setLoading(true);
      _setError('');

      final user = _auth.currentUser;
      if (user == null) return;

      final doc = await _firestore
          .collection('tourists')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        _currentTourist = Tourist.fromMap(doc.data()!);
        notifyListeners();
      }
    } catch (e) {
      _setError('Failed to load tourist data: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // Update tourist profile
  Future<bool> updateTouristProfile({
    String? name,
    String? email,
    String? phoneNumber,
    TouristItinerary? itinerary,
    TouristPreferences? preferences,
    File? newProfileImage,
  }) async {
    try {
      _setLoading(true);
      _setError('');

      final user = _auth.currentUser;
      if (user == null || _currentTourist == null) {
        throw Exception('Tourist not found');
      }

      Map<String, dynamic> updates = {
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      // Update profile image if provided
      if (newProfileImage != null) {
        final newImageUrl = await _uploadProfileImage(user.uid, newProfileImage);
        updates['profileImageUrl'] = newImageUrl;
      }

      // Update other fields
      if (name != null) updates['name'] = name;
      if (email != null) updates['email'] = email;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (itinerary != null) updates['itinerary'] = itinerary.toMap();
      if (preferences != null) updates['preferences'] = preferences.toMap();

      // Update in Firestore
      await _firestore
          .collection('tourists')
          .doc(user.uid)
          .update(updates);

      // Reload current tourist data
      await loadCurrentTourist();

      return true;
    } catch (e) {
      _setError('Update failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Update safety score
  Future<void> updateSafetyScore({
    int? overall,
    String? riskLevel,
    List<String>? factors,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || _currentTourist == null) return;

      final currentScore = _currentTourist!.safetyScore;
      
      // Calculate the new overall score based on factors
      int newOverallScore = overall ?? currentScore.score;
      String newRiskLevel = riskLevel ?? currentScore.riskLevel;
      List<String> newFactors = factors ?? currentScore.factors;
      
      final newScore = TouristSafetyScore(
        score: newOverallScore,
        riskLevel: newRiskLevel,
        factors: newFactors,
        lastUpdated: DateTime.now(),
      );

      await _firestore
          .collection('tourists')
          .doc(user.uid)
          .update({
        'safetyScore': newScore.toMap(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      // Reload current tourist data
      await loadCurrentTourist();
    } catch (e) {
      debugPrint('Failed to update safety score: $e');
    }
  }

  // Verify tourist by authorities
  Future<bool> verifyTourist(String touristId, {required bool approved}) async {
    try {
      await _firestore
          .collection('tourists')
          .doc(touristId)
          .update({
        'isVerified': approved,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      // Update verification request status
      await _firestore
          .collection('verification_requests')
          .where('touristId', isEqualTo: touristId)
          .get()
          .then((querySnapshot) {
        for (var doc in querySnapshot.docs) {
          doc.reference.update({
            'status': approved ? 'approved' : 'rejected',
            'processedAt': Timestamp.fromDate(DateTime.now()),
          });
        }
      });

      return true;
    } catch (e) {
      _setError('Verification failed: ${e.toString()}');
      return false;
    }
  }

  // Search tourist by QR code
  Future<Tourist?> searchTouristByQR(String qrData) async {
    try {
      final querySnapshot = await _firestore
          .collection('tourists')
          .where('qrCodeData', isEqualTo: qrData)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return Tourist.fromMap(querySnapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      _setError('Search failed: ${e.toString()}');
      return null;
    }
  }

  // Get tourist by ID
  Future<Tourist?> getTouristById(String touristId) async {
    try {
      final doc = await _firestore
          .collection('tourists')
          .doc(touristId)
          .get();

      if (doc.exists) {
        return Tourist.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      _setError('Failed to get tourist: ${e.toString()}');
      return null;
    }
  }

  // Get tourists by nationality (for statistics)
  Future<List<Tourist>> getTouristsByNationality(String nationality) async {
    try {
      final querySnapshot = await _firestore
          .collection('tourists')
          .where('nationality', isEqualTo: nationality)
          .where('isVerified', isEqualTo: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Tourist.fromMap(doc.data()))
          .toList();
    } catch (e) {
      _setError('Failed to get tourists: ${e.toString()}');
      return [];
    }
  }

  // Get safety score statistics
  Future<Map<String, dynamic>> getSafetyScoreStatistics() async {
    try {
      final querySnapshot = await _firestore
          .collection('tourists')
          .where('isVerified', isEqualTo: true)
          .get();

      if (querySnapshot.docs.isEmpty) return {};

      double totalScore = 0;
      Map<String, int> riskLevelCounts = {'LOW': 0, 'MEDIUM': 0, 'HIGH': 0, 'CRITICAL': 0};
      int count = querySnapshot.docs.length;

      for (var doc in querySnapshot.docs) {
        final tourist = Tourist.fromMap(doc.data());
        totalScore += tourist.safetyScore.score.toDouble();
        String riskLevel = tourist.safetyScore.riskLevel;
        riskLevelCounts[riskLevel] = (riskLevelCounts[riskLevel] ?? 0) + 1;
      }

      return {
        'averageScore': totalScore / count,
        'riskLevelDistribution': riskLevelCounts.map((key, value) => MapEntry(key, value.toDouble())),
        'totalTourists': count.toDouble(),
      };
    } catch (e) {
      _setError('Failed to get statistics: ${e.toString()}');
      return {};
    }
  }

  // Upload profile image to Firebase Storage
  Future<String> _uploadProfileImage(String userId, File imageFile) async {
    try {
      final ref = _storage
          .ref()
          .child('tourist_profiles')
          .child('$userId.jpg');

      final uploadTask = await ref.putFile(imageFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }

  // Generate QR code data with encryption
  String _generateQRCodeData(String userId, Tourist tourist) {
    final data = {
      'id': userId,
      'name': tourist.name,
      'phone': tourist.phoneNumber,
      'nationality': tourist.nationality,
      'passport': tourist.passportNumber,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    final jsonString = jsonEncode(data);
    final bytes = utf8.encode(jsonString);
    final digest = sha256.convert(bytes);
    
    // In a real implementation, you would use proper encryption
    // For demo purposes, we're using a simple encoding
    return 'SMART_TOURIST_V1|${base64Encode(bytes)}|${digest.toString().substring(0, 8)}';
  }

  // Create verification request for authorities
  Future<void> _createVerificationRequest(Tourist tourist) async {
    try {
      await _firestore
          .collection('verification_requests')
          .add({
        'touristId': tourist.id,
        'touristName': tourist.name,
        'nationality': tourist.nationality,
        'passportNumber': tourist.passportNumber,
        'profileImageUrl': tourist.profileImageUrl,
        'requestedAt': Timestamp.fromDate(DateTime.now()),
        'status': 'pending',
        'priority': _getVerificationPriority(tourist),
      });
    } catch (e) {
      // Don't throw error for verification request failure
      debugPrint('Failed to create verification request: $e');
    }
  }

  // Determine verification priority
  String _getVerificationPriority(Tourist tourist) {
    // High priority for certain nationalities or travel patterns
    const highPriorityCountries = ['Pakistan', 'Afghanistan', 'Iran'];
    
    if (highPriorityCountries.contains(tourist.nationality)) {
      return 'high';
    }
    
    // Check if tourist has multiple destinations
    if (tourist.itinerary != null && 
        tourist.itinerary!.destinations.length > 5) {
      return 'medium';
    }
    
    return 'normal';
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = '';
    notifyListeners();
  }
}
