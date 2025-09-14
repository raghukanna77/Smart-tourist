import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/tourist.dart';
import '../models/sos_alert.dart';
import '../models/efir_report.dart';
import '../models/digital_id.dart';

class FirebaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection names
  static const String _touristsCollection = 'tourists';
  static const String _sosAlertsCollection = 'sos_alerts';
  static const String _efirReportsCollection = 'efir_reports';
  static const String _digitalIdsCollection = 'digital_ids';
  static const String _locationsCollection = 'locations';
  static const String _anomaliesCollection = 'anomalies';

  bool _isLoading = false;
  String? _errorMessage;

  // Getters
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

  // TOURIST OPERATIONS

  // Create tourist profile
  Future<bool> createTourist(Tourist tourist) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_touristsCollection)
          .doc(tourist.id)
          .set(tourist.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error creating tourist profile: $e');
      return false;
    }
  }

  // Get tourist profile
  Future<Tourist?> getTourist(String touristId) async {
    try {
      _setLoading(true);
      _setError(null);

      final doc = await _firestore
          .collection(_touristsCollection)
          .doc(touristId)
          .get();

      _setLoading(false);

      if (doc.exists) {
        return Tourist.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      _setLoading(false);
      _setError('Error fetching tourist profile: $e');
      return null;
    }
  }

  // Update tourist profile
  Future<bool> updateTourist(Tourist tourist) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_touristsCollection)
          .doc(tourist.id)
          .update(tourist.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error updating tourist profile: $e');
      return false;
    }
  }

  // SOS ALERT OPERATIONS

  // Create SOS alert
  Future<bool> createSOSAlert(SOSAlert alert) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_sosAlertsCollection)
          .doc(alert.id)
          .set(alert.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error creating SOS alert: $e');
      return false;
    }
  }

  // Get SOS alerts for tourist
  Future<List<SOSAlert>> getSOSAlerts(String touristId) async {
    try {
      _setLoading(true);
      _setError(null);

      final querySnapshot = await _firestore
          .collection(_sosAlertsCollection)
          .where('touristId', isEqualTo: touristId)
          .orderBy('createdAt', descending: true)
          .get();

      _setLoading(false);

      return querySnapshot.docs
          .map((doc) => SOSAlert.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      _setLoading(false);
      _setError('Error fetching SOS alerts: $e');
      return [];
    }
  }

  // Update SOS alert
  Future<bool> updateSOSAlert(SOSAlert alert) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_sosAlertsCollection)
          .doc(alert.id)
          .update(alert.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error updating SOS alert: $e');
      return false;
    }
  }

  // Listen to SOS alerts real-time
  Stream<List<SOSAlert>> listenToSOSAlerts(String touristId) {
    return _firestore
        .collection(_sosAlertsCollection)
        .where('touristId', isEqualTo: touristId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SOSAlert.fromMap(doc.data(), doc.id))
            .toList());
  }

  // E-FIR OPERATIONS

  // Create E-FIR report
  Future<bool> createEFIRReport(EFIRReport report) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_efirReportsCollection)
          .doc(report.id)
          .set(report.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error creating E-FIR report: $e');
      return false;
    }
  }

  // Get E-FIR reports for tourist
  Future<List<EFIRReport>> getEFIRReports(String touristId) async {
    try {
      _setLoading(true);
      _setError(null);

      final querySnapshot = await _firestore
          .collection(_efirReportsCollection)
          .where('touristId', isEqualTo: touristId)
          .orderBy('submittedAt', descending: true)
          .get();

      _setLoading(false);

      return querySnapshot.docs
          .map((doc) => EFIRReport.fromMap(doc.data()))
          .toList();
    } catch (e) {
      _setLoading(false);
      _setError('Error fetching E-FIR reports: $e');
      return [];
    }
  }

  // Update E-FIR report
  Future<bool> updateEFIRReport(EFIRReport report) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_efirReportsCollection)
          .doc(report.id)
          .update(report.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error updating E-FIR report: $e');
      return false;
    }
  }

  // DIGITAL ID OPERATIONS

  // Create digital ID
  Future<bool> createDigitalID(DigitalID digitalId) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firestore
          .collection(_digitalIdsCollection)
          .doc(digitalId.id)
          .set(digitalId.toMap());

      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error creating digital ID: $e');
      return false;
    }
  }

  // Get digital ID
  Future<DigitalID?> getDigitalID(String touristId) async {
    try {
      _setLoading(true);
      _setError(null);

      final querySnapshot = await _firestore
          .collection(_digitalIdsCollection)
          .where('touristId', isEqualTo: touristId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      _setLoading(false);

      if (querySnapshot.docs.isNotEmpty) {
        return DigitalID.fromMap(querySnapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      _setLoading(false);
      _setError('Error fetching digital ID: $e');
      return null;
    }
  }

  // Verify digital ID by QR code
  Future<Tourist?> verifyDigitalID(String qrCode) async {
    try {
      _setLoading(true);
      _setError(null);

      final digitalIdQuery = await _firestore
          .collection(_digitalIdsCollection)
          .where('qrCode', isEqualTo: qrCode)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (digitalIdQuery.docs.isEmpty) {
        _setLoading(false);
        _setError('Invalid QR code');
        return null;
      }

      final digitalId = DigitalID.fromMap(digitalIdQuery.docs.first.data());
      
      if (digitalId.isExpired) {
        _setLoading(false);
        _setError('Digital ID has expired');
        return null;
      }

      final tourist = await getTourist(digitalId.touristId);
      _setLoading(false);
      return tourist;
    } catch (e) {
      _setLoading(false);
      _setError('Error verifying digital ID: $e');
      return null;
    }
  }

  // LOCATION TRACKING

  // Save location
  Future<bool> saveLocation({
    required String touristId,
    required double latitude,
    required double longitude,
    required DateTime timestamp,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await _firestore
          .collection(_locationsCollection)
          .add({
        'touristId': touristId,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': Timestamp.fromDate(timestamp),
        'metadata': metadata ?? {},
      });

      return true;
    } catch (e) {
      _setError('Error saving location: $e');
      return false;
    }
  }

  // Get recent locations
  Future<List<Map<String, dynamic>>> getRecentLocations(
    String touristId, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection(_locationsCollection)
          .where('touristId', isEqualTo: touristId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      _setError('Error fetching locations: $e');
      return [];
    }
  }

  // ANOMALY DETECTION

  // Save anomaly
  Future<bool> saveAnomaly({
    required String touristId,
    required String type,
    required String description,
    required Map<String, dynamic> data,
  }) async {
    try {
      await _firestore
          .collection(_anomaliesCollection)
          .add({
        'touristId': touristId,
        'type': type,
        'description': description,
        'data': data,
        'timestamp': Timestamp.now(),
        'isResolved': false,
      });

      return true;
    } catch (e) {
      _setError('Error saving anomaly: $e');
      return false;
    }
  }

  // FILE STORAGE OPERATIONS

  // Upload file to Firebase Storage
  Future<String?> uploadFile({
    required String path,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      final ref = _storage.ref().child('$path/$fileName');
      final uploadTask = ref.putData(Uint8List.fromList(fileBytes));
      
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      _setLoading(false);
      return downloadUrl;
    } catch (e) {
      _setLoading(false);
      _setError('Error uploading file: $e');
      return null;
    }
  }

  // Delete file from Firebase Storage
  Future<bool> deleteFile(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
      return true;
    } catch (e) {
      _setError('Error deleting file: $e');
      return false;
    }
  }

  // BATCH OPERATIONS

  // Batch write operations
  Future<bool> batchWrite(List<Map<String, dynamic>> operations) async {
    try {
      _setLoading(true);
      _setError(null);

      final batch = _firestore.batch();

      for (final operation in operations) {
        final docRef = _firestore
            .collection(operation['collection'])
            .doc(operation['docId']);
        
        switch (operation['type']) {
          case 'set':
            batch.set(docRef, operation['data']);
            break;
          case 'update':
            batch.update(docRef, operation['data']);
            break;
          case 'delete':
            batch.delete(docRef);
            break;
        }
      }

      await batch.commit();
      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error performing batch operation: $e');
      return false;
    }
  }
}
