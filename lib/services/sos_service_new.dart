import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/sos_alert.dart';

class SOSService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isEmergencyActive = false;
  SOSAlert? _activeAlert;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  bool get isEmergencyActive => _isEmergencyActive;
  SOSAlert? get activeAlert => _activeAlert;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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

  // Send SOS Alert with Firebase
  Future<bool> sendSOSAlert({
    required String emergencyType,
    required double latitude,
    required double longitude,
    required String address,
    String? additionalInfo,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get user data from Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};

      // Create SOS alert document
      final alertData = {
        'userEmail': user.email ?? userData['email'] ?? '',
        'userName': userData['name'] ?? user.displayName ?? 'Tourist',
        'emergencyType': emergencyType,
        'location': {
          'latitude': latitude,
          'longitude': longitude,
          'address': address,
        },
        'additionalInfo': additionalInfo,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'isResolved': false,
        'isEmergency': true,
      };

      // Save to Firestore
      final docRef = await _firestore.collection('sos_alerts').add(alertData);

      // Update user's emergency count
      await _firestore.collection('users').doc(user.uid).update({
        'lastEmergencyAt': FieldValue.serverTimestamp(),
        'emergencyCount': FieldValue.increment(1),
      });

      _isEmergencyActive = true;
      debugPrint('SOS Alert sent with ID: ${docRef.id}');
      return true;
    } catch (e) {
      debugPrint('Error sending SOS alert: $e');
      _setError('Failed to send SOS alert');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Cancel SOS Alert
  Future<bool> cancelSOSAlert(String alertId) async {
    try {
      await _firestore.collection('sos_alerts').doc(alertId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
      
      _isEmergencyActive = false;
      _activeAlert = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error cancelling SOS alert: $e');
      return false;
    }
  }

  // Get user's SOS alerts from Firestore
  Future<List<SOSAlert>> getUserSOSAlerts() async {
    try {
      _setLoading(true);
      _setError(null);

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

    final querySnapshot = await _firestore
      .collection('sos_alerts')
      .orderBy('createdAt', descending: true)
      .get();

      final alerts = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return SOSAlert(
          id: doc.id,
          userEmail: data['userEmail'] ?? '',
          userName: data['userName'] ?? '',
          emergencyType: data['emergencyType'] ?? '',
          location: data['location'] ?? {},
          additionalInfo: data['additionalInfo'],
          status: data['status'] ?? 'pending',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isResolved: data['isResolved'] ?? false,
        );
      }).toList();

      _setLoading(false);
      return alerts;
    } catch (e) {
      debugPrint('Error getting SOS alerts: $e');
      _setError('Failed to load SOS alerts');
      _setLoading(false);
      return [];
    }
  }

  // Listen to real-time SOS updates
  Stream<List<SOSAlert>> listenToUserSOSAlerts() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('sos_alerts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return SOSAlert(
          id: doc.id,
          userEmail: data['userEmail'] ?? '',
          userName: data['userName'] ?? '',
          emergencyType: data['emergencyType'] ?? '',
          location: data['location'] ?? {},
          additionalInfo: data['additionalInfo'],
          status: data['status'] ?? 'pending',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isResolved: data['isResolved'] ?? false,
        );
      }).toList();
    });
  }

  // Quick emergency helpers
  Future<bool> sendMedicalEmergency({
    required double latitude,
    required double longitude,
    required String address,
    String? description,
  }) async {
    return await sendSOSAlert(
      emergencyType: 'Medical Emergency',
      latitude: latitude,
      longitude: longitude,
      address: address,
      additionalInfo: description ?? 'Medical emergency reported',
    );
  }

  Future<bool> sendSecurityThreat({
    required double latitude,
    required double longitude,
    required String address,
    String? description,
  }) async {
    return await sendSOSAlert(
      emergencyType: 'Security Threat',
      latitude: latitude,
      longitude: longitude,
      address: address,
      additionalInfo: description ?? 'Security threat reported',
    );
  }

  Future<bool> sendGeneralEmergency({
    required double latitude,
    required double longitude,
    required String address,
    String? description,
  }) async {
    return await sendSOSAlert(
      emergencyType: 'General Emergency',
      latitude: latitude,
      longitude: longitude,
      address: address,
      additionalInfo: description ?? 'General emergency reported',
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
