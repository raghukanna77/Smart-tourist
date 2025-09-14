import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math';
import '../models/tourist.dart';
import '../models/sos_alert.dart';
import '../services/location_service.dart';
import '../services/sos_service.dart';

class AnomalyDetectionService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final LocationService _locationService = LocationService();
  final SOSService _sosService = SOSService();

  // Anomaly detection settings
  static const Duration _inactivityThreshold = Duration(hours: 6);
  static const double _routeDeviationThreshold = 2.0; // km
  static const double _speedThreshold = 120.0; // km/h for safety
  static const double _dangerZoneRadius = 1.0; // km

  bool _isMonitoring = false;
  bool get isMonitoring => _isMonitoring;

  Map<String, dynamic> _lastKnownState = {};
  List<Position> _locationHistory = [];
  DateTime? _lastActivityTime;
  
  List<DangerZone> _dangerZones = [];
  List<SafeZone> _safeZones = [];

  // Start monitoring tourist
  Future<void> startMonitoring() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      _isMonitoring = true;
      _lastActivityTime = DateTime.now();
      
      // Load danger and safe zones
      await _loadZones();
      
      // Start location tracking
      _locationService.startLocationTracking();
      
      // Listen to location updates
      _locationService.addListener(_onLocationUpdate);
      
      notifyListeners();
      
      // Start periodic checks
      _startPeriodicChecks();
      
    } catch (e) {
      debugPrint('Error starting anomaly monitoring: $e');
    }
  }

  // Stop monitoring
  void stopMonitoring() {
    _isMonitoring = false;
    _locationService.removeListener(_onLocationUpdate);
    notifyListeners();
  }

  // Handle location updates
  void _onLocationUpdate() {
    if (!_isMonitoring) return;
    
    final currentLocation = _locationService.currentPosition;
    if (currentLocation != null) {
      _locationHistory.add(currentLocation);
      _lastActivityTime = DateTime.now();
      
      // Keep only last 50 locations to avoid memory issues
      if (_locationHistory.length > 50) {
        _locationHistory.removeAt(0);
      }
      
      // Check for anomalies
      _checkForAnomalies(currentLocation);
    }
  }

  // Main anomaly detection logic
  Future<void> _checkForAnomalies(Position currentLocation) async {
    try {
      // Check route deviation
      await _checkRouteDeviation(currentLocation);
      
      // Check speed anomaly
      _checkSpeedAnomaly(currentLocation);
      
      // Check danger zone proximity
      await _checkDangerZoneProximity(currentLocation);
      
      // Check if tourist is in safe zone during night hours
      _checkNightTimeSafety(currentLocation);
      
      // Update last known state
      _updateLastKnownState(currentLocation);
      
    } catch (e) {
      debugPrint('Error in anomaly detection: $e');
    }
  }

  // Check for route deviation from planned itinerary
  Future<void> _checkRouteDeviation(Position currentLocation) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Get tourist's planned itinerary
      final touristDoc = await _firestore.collection('tourists').doc(user.uid).get();
      if (!touristDoc.exists) return;

      final tourist = Tourist.fromMap(touristDoc.data()!);
      if (tourist.itinerary == null) return;

      // Check if current location is significantly far from planned destinations
      bool isNearPlannedLocation = false;
      for (var destination in tourist.itinerary!.destinations) {
        // Calculate distance to planned destination
        double distance = _calculateDistance(
          currentLocation.latitude!,
          currentLocation.longitude!,
          destination.latitude,
          destination.longitude,
        );
        
        if (distance < 500) { // Within 500 meters
          isNearPlannedLocation = true;
          break;
        }
      }
        if (_locationHistory.length >= 2) {
          final prevLocation = _locationHistory[_locationHistory.length - 2];
          final distance = Geolocator.distanceBetween(
            prevLocation.latitude,
            prevLocation.longitude,
            currentLocation.latitude,
            currentLocation.longitude,
          ) / 1000; // Convert to km

          if (distance > _routeDeviationThreshold) {
            await _triggerAnomaly(
              type: AnomalyType.routeDeviation,
              severity: AnomalySeverity.medium,
              description: 'Tourist has deviated significantly from planned route',
              location: currentLocation,
              additionalData: {
                'deviation_distance': distance,
                'threshold': _routeDeviationThreshold,
              },
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking route deviation: $e');
    }
  }

  // Check for unusual speed (too fast - possible accident/emergency)
  void _checkSpeedAnomaly(Position currentLocation) {
    if (_locationHistory.length < 2) return;

    try {
      final prevLocation = _locationHistory[_locationHistory.length - 2];
      final distance = Geolocator.distanceBetween(
        prevLocation.latitude,
        prevLocation.longitude,
        currentLocation.latitude,
        currentLocation.longitude,
      );

      final timeDiff = currentLocation.timestamp!.difference(prevLocation.timestamp!);
      final speed = (distance / timeDiff.inSeconds) * 3.6; // km/h

      if (speed > _speedThreshold) {
        _triggerAnomaly(
          type: AnomalyType.unusualSpeed,
          severity: AnomalySeverity.high,
          description: 'Tourist moving at unusual speed, possible emergency',
          location: currentLocation,
          additionalData: {
            'speed': speed,
            'threshold': _speedThreshold,
          },
        );
      }
    } catch (e) {
      debugPrint('Error checking speed anomaly: $e');
    }
  }

  // Check if tourist enters danger zone
  Future<void> _checkDangerZoneProximity(Position currentLocation) async {
    for (DangerZone zone in _dangerZones) {
      final distance = Geolocator.distanceBetween(
        zone.latitude,
        zone.longitude,
        currentLocation.latitude,
        currentLocation.longitude,
      ) / 1000; // Convert to km

      if (distance <= _dangerZoneRadius) {
        await _triggerAnomaly(
          type: AnomalyType.dangerZone,
          severity: AnomalySeverity.high,
          description: 'Tourist entered danger zone: ${zone.name}',
          location: currentLocation,
          additionalData: {
            'zone_name': zone.name,
            'zone_type': zone.type,
            'distance': distance,
          },
        );
      }
    }
  }

  // Check if tourist is in safe area during night time
  void _checkNightTimeSafety(Position currentLocation) {
    final now = DateTime.now();
    final isNightTime = now.hour >= 22 || now.hour <= 6;

    if (!isNightTime) return;

    // Check if tourist is in a safe zone
    bool isInSafeZone = false;
    for (SafeZone zone in _safeZones) {
      final distance = Geolocator.distanceBetween(
        zone.latitude,
        zone.longitude,
        currentLocation.latitude,
        currentLocation.longitude,
      ) / 1000;

      if (distance <= zone.radius) {
        isInSafeZone = true;
        break;
      }
    }

    if (!isInSafeZone) {
      _triggerAnomaly(
        type: AnomalyType.nightTimeUnsafe,
        severity: AnomalySeverity.medium,
        description: 'Tourist not in safe zone during night hours',
        location: currentLocation,
        additionalData: {
          'time': now.toIso8601String(),
          'hour': now.hour,
        },
      );
    }
  }

  // Start periodic checks for inactivity
  void _startPeriodicChecks() {
    // Check every 30 minutes for inactivity
    Stream.periodic(const Duration(minutes: 30)).listen((_) {
      if (!_isMonitoring) return;
      _checkInactivity();
    });
  }

  // Check for inactivity anomaly
  void _checkInactivity() {
    if (_lastActivityTime == null) return;

    final now = DateTime.now();
    final inactiveDuration = now.difference(_lastActivityTime!);

    if (inactiveDuration > _inactivityThreshold) {
      _triggerAnomaly(
        type: AnomalyType.inactivity,
        severity: AnomalySeverity.high,
        description: 'Tourist has been inactive for ${inactiveDuration.inHours} hours',
        location: _locationHistory.isNotEmpty ? _locationHistory.last : null,
        additionalData: {
          'inactive_duration_hours': inactiveDuration.inHours,
          'last_activity': _lastActivityTime!.toIso8601String(),
        },
      );
    }
  }

  // Trigger anomaly alert
  Future<void> _triggerAnomaly({
    required AnomalyType type,
    required AnomalySeverity severity,
    required String description,
    Position? location,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Create anomaly record
      final anomaly = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'touristId': user.uid,
        'type': type.toString(),
        'severity': severity.toString(),
        'description': description,
        'timestamp': Timestamp.fromDate(DateTime.now()),
        'location': location != null ? {
          'latitude': location.latitude,
          'longitude': location.longitude,
        } : null,
        'additionalData': additionalData ?? {},
        'isResolved': false,
        'autoGenerated': true,
      };

      // Save to Firestore
      await _firestore.collection('anomalies').add(anomaly);

      // For high severity anomalies, trigger automatic SOS
      if (severity == AnomalySeverity.high) {
        await _sosService.sendSOSAlert(
          emergencyType: 'Automatic Detection',
          description: 'Anomaly Detected: $description',
          location: location,
        );
      }

      // Notify authorities
      await _notifyAuthorities(anomaly);

    } catch (e) {
      debugPrint('Error triggering anomaly: $e');
    }
  }

  // Load danger and safe zones from Firestore
  Future<void> _loadZones() async {
    try {
      // Load danger zones
      final dangerZonesSnapshot = await _firestore.collection('danger_zones').get();
      _dangerZones = dangerZonesSnapshot.docs
          .map((doc) => DangerZone.fromMap(doc.data()))
          .toList();

      // Load safe zones
      final safeZonesSnapshot = await _firestore.collection('safe_zones').get();
      _safeZones = safeZonesSnapshot.docs
          .map((doc) => SafeZone.fromMap(doc.data()))
          .toList();

    } catch (e) {
      debugPrint('Error loading zones: $e');
    }
  }

  // Notify authorities about anomaly
  Future<void> _notifyAuthorities(Map<String, dynamic> anomaly) async {
    try {
      await _firestore.collection('authority_alerts').add({
        'anomalyId': anomaly['id'],
        'touristId': anomaly['touristId'],
        'type': 'anomaly_detection',
        'severity': anomaly['severity'],
        'description': anomaly['description'],
        'timestamp': anomaly['timestamp'],
        'location': anomaly['location'],
        'isRead': false,
        'requiresAction': anomaly['severity'] == 'AnomalySeverity.high',
      });
    } catch (e) {
      debugPrint('Error notifying authorities: $e');
    }
  }

  // Update last known state
  void _updateLastKnownState(Position location) {
    _lastKnownState = {
      'latitude': location.latitude,
      'longitude': location.longitude,
      'timestamp': location.timestamp?.toIso8601String(),
      'speed': location.speed,
      'heading': location.heading,
    };
  }

  // Update activity timestamp (called by app interactions)
  void updateActivity() {
    _lastActivityTime = DateTime.now();
  }
}

// Anomaly types
enum AnomalyType {
  inactivity,
  routeDeviation,
  dangerZone,
  unusualSpeed,
  nightTimeUnsafe,
  geofenceViolation,
}

// Anomaly severity levels
enum AnomalySeverity {
  low,
  medium,
  high,
  critical,
}

// Danger zone model
class DangerZone {
  final String id;
  final String name;
  final String type;
  final double latitude;
  final double longitude;
  final double radius;
  final String description;

  DangerZone({
    required this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.description,
  });

  factory DangerZone.fromMap(Map<String, dynamic> map) {
    return DangerZone(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      radius: (map['radius'] ?? 1.0).toDouble(),
      description: map['description'] ?? '',
    );
  }
}

// Safe zone model
class SafeZone {
  final String id;
  final String name;
  final String type;
  final double latitude;
  final double longitude;
  final double radius;
  final String description;

  SafeZone({
    required this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.description,
  });

  factory SafeZone.fromMap(Map<String, dynamic> map) {
    return SafeZone(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      radius: (map['radius'] ?? 1.0).toDouble(),
      description: map['description'] ?? '',
    );
  }
}
