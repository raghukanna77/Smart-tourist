import 'package:flutter/foundation.dart';

class MockMongoDBService {
  static bool _isConnected = false;
  static List<Map<String, dynamic>> _sosAlerts = [];
  
  static Future<void> connect() async {
    if (kIsWeb) {
      // Mock connection for web
      await Future.delayed(Duration(milliseconds: 500));
      _isConnected = true;
      print('✅ Mock MongoDB connected (Web mode)');
      return;
    }
    
    // Real MongoDB connection for mobile/desktop
    throw UnimplementedError('Use real MongoDBService for non-web platforms');
  }
  
  static bool get isConnected => _isConnected;
  
  static Future<List<Map<String, dynamic>>> getMockTourists() async {
    await Future.delayed(Duration(milliseconds: 200));
    return [
      {
        'digitalId': 'ST12345',
        'name': 'John Doe',
        'email': 'john.doe@example.com',
        'phone': '+1234567890',
        'userType': 'tourist',
        'nationality': 'USA',
        'passportNumber': 'US123456789',
        'isVerified': true,
        'emergencyContacts': [
          {'name': 'Jane Doe', 'phone': '+1234567891', 'relation': 'spouse'}
        ],
        'createdAt': DateTime.now(),
      },
      {
        'digitalId': 'ST12346',
        'name': 'Alice Smith',
        'email': 'alice.smith@example.com',
        'phone': '+1234567892',
        'userType': 'tourist',
        'nationality': 'UK',
        'passportNumber': 'UK987654321',
        'isVerified': true,
        'emergencyContacts': [
          {'name': 'Bob Smith', 'phone': '+1234567893', 'relation': 'father'}
        ],
        'createdAt': DateTime.now(),
      },
    ];
  }
  
  static Future<List<Map<String, dynamic>>> getMockSOSAlerts() async {
    await Future.delayed(Duration(milliseconds: 200));
    
    // Initialize with default mock alert if empty
    if (_sosAlerts.isEmpty) {
      _sosAlerts = [
        {
          'alertId': 'SOS001',
          'touristId': 'ST12345',
          'touristName': 'Rajesh Kumar',
          'emergencyType': 'Medical Emergency',
          'location': {
            'latitude': 11.0765,
            'longitude': 77.1420,
            'timestamp': DateTime.now().subtract(Duration(minutes: 15)).toIso8601String(),
          },
          'routedToStation': {
            'stationId': 'PS001',
            'stationName': 'Coimbatore Central Police Station',
            'distanceKm': 2.5,
            'estimatedResponseTime': 8,
            'contactNumber': '+91-422-2345-678',
            'officerInCharge': 'Inspector Rajesh Kumar',
            'outsideJurisdiction': false,
          },
          'status': 'Active',
          'priority': 'Critical',
          'timestamp': DateTime.now().subtract(Duration(minutes: 15)).toIso8601String(),
          'additionalInfo': 'Tourist collapsed at tourist site',
          'responseTeam': 'Alpha Team',
          'estimatedArrival': '5 minutes',
        },
      ];
    }
    
    return List.from(_sosAlerts);
  }
  
  static Future<List<Map<String, dynamic>>> getMockRestrictedAreas() async {
    await Future.delayed(Duration(milliseconds: 200));
    return [
      {
        'areaId': 'RA001',
        'name': 'High Crime Zone - Downtown',
        'coordinates': [
          {'lat': 40.7128, 'lng': -74.0060},
          {'lat': 40.7138, 'lng': -74.0070},
          {'lat': 40.7118, 'lng': -74.0080},
          {'lat': 40.7108, 'lng': -74.0050}
        ],
        'restrictionLevel': 'High',
        'description': 'High crime rate area, tourists advised to avoid after 10 PM',
        'activeFrom': '22:00',
        'activeTo': '06:00',
        'createdAt': DateTime.now(),
      },
    ];
  }
  
  static Future<List<Map<String, dynamic>>> getMockEFIRReports() async {
    await Future.delayed(Duration(milliseconds: 200));
    return [
      {
        'firId': 'FIR001',
        'reportedBy': 'ST12345',
        'incidentType': 'Theft',
        'description': 'Mobile phone and wallet stolen while visiting Marudhamalai Temple',
        'location': 'Marudhamalai Temple, Coimbatore',
        'latitude': 11.0765,
        'longitude': 77.1420,
        'timestamp': DateTime.now().subtract(Duration(hours: 2)),
        'status': 'Filed',
        'assignedOfficer': 'PL001',
        'priority': 'Medium',
        'evidenceUrls': [],
      },
    ];
  }
  
  static Future<List<Map<String, dynamic>>> getMockDeviceLocations() async {
    await Future.delayed(Duration(milliseconds: 200));
    return [
      {
        'deviceId': 'ST12345',
        'userId': 'ST12345',
        'latitude': 11.0765,
        'longitude': 77.1420,
        'accuracy': 5.0,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'locationName': 'Coimbatore City Center, Tamil Nadu',
        'speed': 0.0,
        'heading': 0.0,
        'address': 'Brookefields Mall, Coimbatore, Tamil Nadu 641001',
      },
      {
        'deviceId': 'ST12346',
        'userId': 'ST12346',
        'latitude': 11.3236,
        'longitude': 77.6742,
        'accuracy': 8.0,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'locationName': 'Ooty Hill Station, Tamil Nadu',
        'speed': 1.2,
        'heading': 45.0,
        'address': 'Botanical Gardens, Ooty, Tamil Nadu 643001',
      },
    ];
  }
  
  // Police Station Routing Methods
  static void addSOSAlert(Map<String, dynamic> alert) {
    _sosAlerts.add(alert);
    print('✅ SOS Alert added to mock database: ${alert['alertId']}');
  }
  
  static void updateSOSAlert(String alertId, Map<String, dynamic> updateData) {
    final index = _sosAlerts.indexWhere((alert) => alert['alertId'] == alertId);
    if (index != -1) {
      _sosAlerts[index].addAll(updateData);
      print('✅ SOS Alert updated: $alertId');
    }
  }
  
  static List<Map<String, dynamic>> getSOSAlertsForStation(String stationId) {
    return _sosAlerts.where((alert) => 
      alert['routedToStation']?['stationId'] == stationId &&
      ['Active', 'Responded', 'En Route'].contains(alert['status'])
    ).toList();
  }
}