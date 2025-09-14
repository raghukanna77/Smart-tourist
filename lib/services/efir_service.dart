import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../models/efir.dart';
import '../models/tourist.dart';

class EFIRService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Uuid _uuid = const Uuid();

  List<EFIR> _userFIRs = [];
  List<EFIR> get userFIRs => _userFIRs;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _error = '';
  String get error => _error;

  // Submit new E-FIR
  Future<String?> submitEFIR({
    required String incidentType,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required DateTime incidentDateTime,
    List<String> attachments = const [],
    Map<String, dynamic> additionalDetails = const {},
  }) async {
    try {
      _setLoading(true);
      _setError('');

      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get tourist details
      final touristDoc = await _firestore
          .collection('tourists')
          .doc(user.uid)
          .get();

      if (!touristDoc.exists) {
        throw Exception('Tourist profile not found');
      }

      final tourist = Tourist.fromMap(touristDoc.data()!);
      
      // Generate unique IDs
      final firId = _uuid.v4();
      final stationCode = _getStationCodeFromLocation(latitude, longitude);
      final firNumber = EFIR.generateFIRNumber(stationCode);

      // Create EFIR object
      final efir = EFIR(
        id: firId,
        touristId: user.uid,
        touristName: tourist.name,
        touristPhone: tourist.phoneNumber,
        incidentType: incidentType,
        description: description,
        location: location,
        latitude: latitude,
        longitude: longitude,
        incidentDateTime: incidentDateTime,
        reportedDateTime: DateTime.now(),
        attachments: attachments,
        stationCode: stationCode,
        firNumber: firNumber,
        additionalDetails: additionalDetails,
      );

      // Save to Firestore
      await _firestore
          .collection('efirs')
          .doc(firId)
          .set(efir.toMap());

      // Send notification to authorities
      await _notifyAuthorities(efir);

      // Refresh user FIRs
      await loadUserFIRs();

      return firNumber;
    } catch (e) {
      _setError('Failed to submit FIR: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Load user's FIRs
  Future<void> loadUserFIRs() async {
    try {
      _setLoading(true);
      _setError('');

      final user = _auth.currentUser;
      if (user == null) return;

      final querySnapshot = await _firestore
          .collection('efirs')
          .where('touristId', isEqualTo: user.uid)
          .orderBy('reportedDateTime', descending: true)
          .get();

      _userFIRs = querySnapshot.docs
          .map((doc) => EFIR.fromMap(doc.data()))
          .toList();

      notifyListeners();
    } catch (e) {
      _setError('Failed to load FIRs: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // Get FIR by ID
  Future<EFIR?> getFIRById(String firId) async {
    try {
      final doc = await _firestore
          .collection('efirs')
          .doc(firId)
          .get();

      if (doc.exists) {
        return EFIR.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      _setError('Failed to get FIR: ${e.toString()}');
      return null;
    }
  }

  // Update FIR status (usually called by authorities)
  Future<bool> updateFIRStatus({
    required String firId,
    required EFIRStatus newStatus,
    required String officerName,
    required String officerId,
    required String updateMessage,
    List<String> attachments = const [],
  }) async {
    try {
      final updateId = _uuid.v4();
      final update = EFIRUpdate(
        id: updateId,
        timestamp: DateTime.now(),
        officerName: officerName,
        officerId: officerId,
        message: updateMessage,
        newStatus: newStatus,
        attachments: attachments,
      );

      await _firestore
          .collection('efirs')
          .doc(firId)
          .update({
        'status': newStatus.toString(),
        'updates': FieldValue.arrayUnion([update.toMap()]),
      });

      // Refresh user FIRs if this belongs to current user
      await loadUserFIRs();

      return true;
    } catch (e) {
      _setError('Failed to update FIR: ${e.toString()}');
      return false;
    }
  }

  // Search FIRs by FIR number
  Future<EFIR?> searchByFIRNumber(String firNumber) async {
    try {
      final querySnapshot = await _firestore
          .collection('efirs')
          .where('firNumber', isEqualTo: firNumber.toUpperCase())
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return EFIR.fromMap(querySnapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      _setError('Failed to search FIR: ${e.toString()}');
      return null;
    }
  }

  // Get FIR statistics for dashboard
  Future<Map<String, int>> getFIRStatistics() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {};

      final querySnapshot = await _firestore
          .collection('efirs')
          .where('touristId', isEqualTo: user.uid)
          .get();

      Map<String, int> stats = {
        'total': 0,
        'submitted': 0,
        'underReview': 0,
        'investigating': 0,
        'resolved': 0,
        'closed': 0,
        'rejected': 0,
      };

      for (var doc in querySnapshot.docs) {
        final efir = EFIR.fromMap(doc.data());
        stats['total'] = (stats['total'] ?? 0) + 1;
        stats[efir.status.toString().split('.').last] = 
            (stats[efir.status.toString().split('.').last] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      _setError('Failed to get statistics: ${e.toString()}');
      return {};
    }
  }

  // Helper method to determine station code based on location
  String _getStationCodeFromLocation(double latitude, double longitude) {
    // This is a simplified version - in real implementation,
    // you would use a geofencing service or API to determine
    // the nearest police station
    
    // For demo purposes, using rough coordinates for major Indian cities
    if (latitude >= 28.4 && latitude <= 28.8 && longitude >= 76.8 && longitude <= 77.3) {
      return 'DEL'; // Delhi
    } else if (latitude >= 18.8 && latitude <= 19.3 && longitude >= 72.7 && longitude <= 73.2) {
      return 'MUM'; // Mumbai
    } else if (latitude >= 12.8 && latitude <= 13.2 && longitude >= 77.4 && longitude <= 77.8) {
      return 'BLR'; // Bangalore
    } else if (latitude >= 13.0 && latitude <= 13.2 && longitude >= 80.1 && longitude <= 80.3) {
      return 'CHE'; // Chennai
    } else if (latitude >= 22.4 && latitude <= 22.7 && longitude >= 88.2 && longitude <= 88.5) {
      return 'KOL'; // Kolkata
    } else {
      return 'GEN'; // General
    }
  }

  // Notify authorities about new FIR
  Future<void> _notifyAuthorities(EFIR efir) async {
    try {
      // In a real implementation, this would:
      // 1. Send push notification to nearby police stations
      // 2. Send SMS/email to designated officers
      // 3. Create entry in authorities' dashboard
      
      // For now, we'll create a notification document
      await _firestore
          .collection('authority_notifications')
          .doc(_uuid.v4())
          .set({
        'firId': efir.id,
        'firNumber': efir.firNumber,
        'incidentType': efir.incidentType,
        'location': efir.location,
        'stationCode': efir.stationCode,
        'priority': _getPriority(efir.incidentType),
        'timestamp': Timestamp.fromDate(DateTime.now()),
        'isRead': false,
      });
    } catch (e) {
      // Don't throw error for notification failure
      debugPrint('Failed to notify authorities: $e');
    }
  }

  // Determine priority based on incident type
  String _getPriority(String incidentType) {
    const highPriority = ['Assault', 'Medical Emergency', 'Theft/Robbery'];
    const mediumPriority = ['Harassment', 'Fraud/Scam', 'Traffic Accident'];
    
    if (highPriority.contains(incidentType)) return 'HIGH';
    if (mediumPriority.contains(incidentType)) return 'MEDIUM';
    return 'LOW';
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
