import 'dart:math';
import 'package:flutter/foundation.dart';

class MockDataService {
  static final MockDataService _instance = MockDataService._internal();
  factory MockDataService() => _instance;
  MockDataService._internal();

  // Mock tourists data
  static final List<Map<String, dynamic>> _mockTourists = [
    {
      'id': 'ST12345',
      'name': 'John Doe',
      'age': 28,
      'nationality': 'American',
      'phone': '+1-555-0123',
      'email': 'john.doe@email.com',
      'checkInDate': '2025-09-10',
      'status': 'verified',
      'location': {
        'latitude': 40.7589,
        'longitude': -73.9851,
        'address': 'Times Square, NYC',
        'lastUpdated': '2025-09-13T10:30:00Z'
      },
      'emergencyContact': {
        'name': 'Jane Doe',
        'phone': '+1-555-0124',
        'relationship': 'Wife'
      }
    },
    {
      'id': 'ST12346',
      'name': 'Alice Smith',
      'age': 32,
      'nationality': 'British',
      'phone': '+44-20-7946-0958',
      'email': 'alice.smith@email.com',
      'checkInDate': '2025-09-11',
      'status': 'verified',
      'location': {
        'latitude': 40.7829,
        'longitude': -73.9654,
        'address': 'Central Park, NYC',
        'lastUpdated': '2025-09-13T11:15:00Z'
      },
      'emergencyContact': {
        'name': 'Bob Smith',
        'phone': '+44-20-7946-0959',
        'relationship': 'Husband'
      }
    }
  ];

  // Mock SOS alerts
  static final List<Map<String, dynamic>> _mockSOSAlerts = [
    {
      'id': 'SOS001',
      'touristId': 'ST12345',
      'touristName': 'John Doe',
      'type': 'medical',
      'priority': 'high',
      'status': 'active',
      'description': 'Emergency medical assistance needed',
      'location': {
        'latitude': 40.7589,
        'longitude': -73.9851,
        'address': 'Times Square, NYC'
      },
      'timestamp': '2025-09-13T10:45:00Z',
      'respondingOfficer': null,
      'estimatedResponseTime': '8 minutes'
    }
  ];

  // Mock E-FIRs
  static final List<Map<String, dynamic>> _mockEFIRs = [
    {
      'id': 'FIR001',
      'touristId': 'ST12346',
      'touristName': 'Alice Smith',
      'incidentType': 'theft',
      'status': 'under_investigation',
      'priority': 'medium',
      'description': 'Theft incident at Statue of Liberty - stolen wallet and phone',
      'location': {
        'latitude': 40.6892,
        'longitude': -74.0445,
        'address': 'Statue of Liberty, NYC'
      },
      'filedDate': '2025-09-12T14:30:00Z',
      'assignedOfficer': 'Officer Johnson',
      'evidence': ['Photo of scene', 'CCTV footage request'],
      'witnesses': ['Tourist guide Maria'],
      'estimatedLoss': '\$500'
    }
  ];

  // Mock restricted areas
  static final List<Map<String, dynamic>> _mockRestrictedAreas = [
    {
      'id': 'RA001',
      'name': 'High Crime Zone Downtown',
      'alertLevel': 'high',
      'status': 'active',
      'reason': 'Increased criminal activity reported',
      'coordinates': {
        'center': {
          'latitude': 40.7614,
          'longitude': -73.9776
        },
        'radius': 500 // meters
      },
      'restrictions': [
        'Avoid walking alone after 9 PM',
        'Report suspicious activities immediately',
        'Use main streets only'
      ],
      'activeFrom': '2025-09-10T00:00:00Z',
      'activeTo': '2025-09-20T23:59:59Z',
      'createdBy': 'Police Command',
      'touristsInArea': 0
    }
  ];

  // Mock device locations
  static final List<Map<String, dynamic>> _mockDeviceLocations = [
    {
      'deviceId': 'DEV001',
      'touristId': 'ST12345',
      'location': {
        'latitude': 40.7589,
        'longitude': -73.9851,
        'address': 'Times Square, NYC'
      },
      'lastUpdated': '2025-09-13T10:30:00Z',
      'batteryLevel': 85,
      'isOnline': true
    },
    {
      'deviceId': 'DEV002',
      'touristId': 'ST12346',
      'location': {
        'latitude': 40.7829,
        'longitude': -73.9654,
        'address': 'Central Park, NYC'
      },
      'lastUpdated': '2025-09-13T11:15:00Z',
      'batteryLevel': 92,
      'isOnline': true
    }
  ];

  // Platform detection
  static bool get isWeb => kIsWeb;
  static bool get shouldUseMockData => isWeb;

  // Get methods
  Future<List<Map<String, dynamic>>> getTourists() async {
    await _simulateNetworkDelay();
    return List.from(_mockTourists);
  }

  Future<List<Map<String, dynamic>>> getSOSAlerts() async {
    await _simulateNetworkDelay();
    return List.from(_mockSOSAlerts);
  }

  Future<List<Map<String, dynamic>>> getEFIRs() async {
    await _simulateNetworkDelay();
    return List.from(_mockEFIRs);
  }

  Future<List<Map<String, dynamic>>> getRestrictedAreas() async {
    await _simulateNetworkDelay();
    return List.from(_mockRestrictedAreas);
  }

  Future<List<Map<String, dynamic>>> getDeviceLocations() async {
    await _simulateNetworkDelay();
    return List.from(_mockDeviceLocations);
  }

  // Search functions
  Future<List<Map<String, dynamic>>> searchTourists(String query) async {
    await _simulateNetworkDelay();
    if (query.isEmpty) return getTourists();
    
    return _mockTourists.where((tourist) {
      return tourist['id'].toString().toLowerCase().contains(query.toLowerCase()) ||
             tourist['name'].toString().toLowerCase().contains(query.toLowerCase()) ||
             tourist['nationality'].toString().toLowerCase().contains(query.toLowerCase());
    }).toList();
  }

  Future<Map<String, dynamic>?> getTouristById(String id) async {
    await _simulateNetworkDelay();
    try {
      return _mockTourists.firstWhere((tourist) => tourist['id'] == id);
    } catch (e) {
      return null;
    }
  }

  // Statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    await _simulateNetworkDelay();
    return {
      'totalTourists': _mockTourists.length,
      'activeSOS': _mockSOSAlerts.where((alert) => alert['status'] == 'active').length,
      'pendingEFIRs': _mockEFIRs.where((fir) => fir['status'] == 'under_investigation').length,
      'restrictedAreas': _mockRestrictedAreas.where((area) => area['status'] == 'active').length,
      'onlineDevices': _mockDeviceLocations.where((device) => device['isOnline'] == true).length,
      'verifiedTourists': _mockTourists.where((tourist) => tourist['status'] == 'verified').length,
      'highPriorityAlerts': _mockSOSAlerts.where((alert) => alert['priority'] == 'high').length,
    };
  }

  // Update functions (for demo purposes)
  Future<bool> updateSOSAlertStatus(String alertId, String status, {String? officerId}) async {
    await _simulateNetworkDelay();
    try {
      final alertIndex = _mockSOSAlerts.indexWhere((alert) => alert['id'] == alertId);
      if (alertIndex != -1) {
        _mockSOSAlerts[alertIndex]['status'] = status;
        if (officerId != null) {
          _mockSOSAlerts[alertIndex]['respondingOfficer'] = officerId;
        }
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateEFIRStatus(String firId, String status) async {
    await _simulateNetworkDelay();
    try {
      final firIndex = _mockEFIRs.indexWhere((fir) => fir['id'] == firId);
      if (firIndex != -1) {
        _mockEFIRs[firIndex]['status'] = status;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Helper method to simulate network delay
  Future<void> _simulateNetworkDelay() async {
    await Future.delayed(Duration(milliseconds: 100 + Random().nextInt(400)));
  }

  // Real-time simulation
  Stream<List<Map<String, dynamic>>> getTouristsStream() {
    return Stream.periodic(const Duration(seconds: 5), (count) {
      // Simulate location updates
      for (var tourist in _mockTourists) {
        final location = tourist['location'];
        // Add small random variations to simulate movement
        location['latitude'] += (Random().nextDouble() - 0.5) * 0.001;
        location['longitude'] += (Random().nextDouble() - 0.5) * 0.001;
        location['lastUpdated'] = DateTime.now().toIso8601String();
      }
      return List.from(_mockTourists);
    });
  }

  Stream<List<Map<String, dynamic>>> getSOSAlertsStream() {
    return Stream.periodic(const Duration(seconds: 3), (count) {
      return List.from(_mockSOSAlerts);
    });
  }
}