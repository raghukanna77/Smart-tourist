import 'package:mongo_dart/mongo_dart.dart';

class MongoDBService {
  static const String CONNECTION_STRING = 'mongodb://localhost:27017/smart_tourist_db';
  static late Db _db;
  static bool _isConnected = false;

  // Collection names
  static const String DEVICE_LOCATIONS = 'devicelocations';
  static const String DEVICES = 'devices';
  static const String EFIRS = 'efirs';
  static const String RESTRICTED_AREAS = 'restrictedareas';
  static const String SOS_ALERTS = 'sosalerts';
  static const String USERS = 'users';

  static Future<void> connect() async {
    try {
      if (_isConnected) return;
      
      print('Connecting to MongoDB at localhost:27017...');
      _db = await Db.create(CONNECTION_STRING);
      await _db.open();
      _isConnected = true;
      print('✅ Connected to MongoDB successfully');
      
      // Initialize collections with sample data
      await _initializeSampleData();
    } catch (e) {
      print('❌ Failed to connect to MongoDB: $e');
      print('Make sure MongoDB is running on localhost:27017');
      throw Exception('MongoDB connection failed: $e');
    }
  }

  static Future<void> disconnect() async {
    if (_isConnected) {
      await _db.close();
      _isConnected = false;
      print('Disconnected from MongoDB');
    }
  }

  static bool get isConnected => _isConnected;

  static Db get database {
    if (!_isConnected) {
      throw Exception('Database not connected. Call connect() first.');
    }
    return _db;
  }

  static DbCollection get deviceLocations => _db.collection(DEVICE_LOCATIONS);
  static DbCollection get devices => _db.collection(DEVICES);
  static DbCollection get efirs => _db.collection(EFIRS);
  static DbCollection get restrictedAreas => _db.collection(RESTRICTED_AREAS);
  static DbCollection get sosAlerts => _db.collection(SOS_ALERTS);
  static DbCollection get users => _db.collection(USERS);

  static Future<void> _initializeSampleData() async {
    try {
      print('🔄 Initializing sample data for police database...');
      
      // Clear existing data to ensure fresh start
      await users.drop();
      await devices.drop();
      await deviceLocations.drop();
      await restrictedAreas.drop();
      await sosAlerts.drop();
      await efirs.drop();
      
      print('�️ Cleared existing collections');
      
      // Insert sample users
      await _insertSampleUsers();
      print('✅ Sample users inserted');
      
      // Insert sample devices
      await _insertSampleDevices();
      print('✅ Sample devices inserted');
      
      // Insert sample device locations
      await _insertSampleDeviceLocations();
      print('✅ Sample device locations inserted');
      
      // Insert sample restricted areas
      await _insertSampleRestrictedAreas();
      print('✅ Sample restricted areas inserted');
      
      // Insert sample SOS alerts
      await _insertSampleSOSAlerts();
      
      // Insert sample eFIRs
      await _insertSampleEFIRs();
      
      print('Sample data initialized successfully');
    } catch (e) {
      print('Error initializing sample data: $e');
    }
  }

  static Future<void> _insertSampleUsers() async {
    final sampleUsers = [
      {
        '_id': ObjectId(),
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
        'updatedAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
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
        'updatedAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'digitalId': 'PL001',
        'name': 'Officer Johnson',
        'email': 'officer.johnson@police.gov',
        'phone': '+1234567894',
        'userType': 'police',
        'badgeNumber': 'BADGE001',
        'department': 'Tourist Safety Division',
        'isVerified': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'digitalId': 'PL002',
        'name': 'Officer Martinez',
        'email': 'officer.martinez@police.gov',
        'phone': '+1234567895',
        'userType': 'police',
        'badgeNumber': 'BADGE002',
        'department': 'Emergency Response',
        'isVerified': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      },
    ];

    await users.insertMany(sampleUsers);
  }

  static Future<void> _insertSampleDevices() async {
    final sampleDevices = [
      {
        '_id': ObjectId(),
        'deviceId': 'DEV001',
        'digitalId': 'ST12345',
        'deviceType': 'smartphone',
        'model': 'iPhone 14',
        'osVersion': 'iOS 16.0',
        'appVersion': '1.0.0',
        'isActive': true,
        'lastSeen': DateTime.now(),
        'batteryLevel': 85,
        'registeredAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'deviceId': 'DEV002',
        'digitalId': 'ST12346',
        'deviceType': 'smartphone',
        'model': 'Samsung Galaxy S23',
        'osVersion': 'Android 13',
        'appVersion': '1.0.0',
        'isActive': true,
        'lastSeen': DateTime.now(),
        'batteryLevel': 92,
        'registeredAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'deviceId': 'DEV003',
        'digitalId': 'ST12345',
        'deviceType': 'smartwatch',
        'model': 'Apple Watch Series 8',
        'osVersion': 'watchOS 9.0',
        'appVersion': '1.0.0',
        'isActive': false,
        'lastSeen': DateTime.now().subtract(Duration(hours: 2)),
        'batteryLevel': 45,
        'registeredAt': DateTime.now().subtract(Duration(days: 5)),
      },
    ];

    await devices.insertMany(sampleDevices);
  }

  static Future<void> _insertSampleDeviceLocations() async {
    final sampleLocations = [
      {
        '_id': ObjectId(),
        'digitalId': 'ST12345',
        'deviceId': 'DEV001',
        'location': {
          'type': 'Point',
          'coordinates': [80.2707, 13.0827] // [longitude, latitude] - Marina Beach, Chennai
        },
        'address': 'Marina Beach, Chennai, Tamil Nadu, India',
        'accuracy': 5.0,
        'altitude': 2.5,
        'speed': 0.0,
        'heading': 0.0,
        'timestamp': DateTime.now(),
        'isEmergency': false,
      },
    ];

    await deviceLocations.insertMany(sampleLocations);
  }

  static Future<void> _insertSampleRestrictedAreas() async {
    final sampleAreas = [
      {
        '_id': ObjectId(),
        'name': 'Military Base Perimeter',
        'description': 'Restricted military area - civilian access prohibited',
        'coordinates': {
          'type': 'Polygon',
          'coordinates': [[
            [80.2500, 13.1000],
            [80.2600, 13.1000],
            [80.2600, 13.1100],
            [80.2500, 13.1100],
            [80.2500, 13.1000]
          ]]
        },
        'restrictionLevel': 'HIGH',
        'authorizedPersonnel': ['military', 'police'],
        'activeFrom': DateTime.now().subtract(Duration(days: 365)),
        'activeTo': DateTime.now().add(Duration(days: 365)),
        'createdBy': 'ADMIN001',
        'createdAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'name': 'Construction Zone',
        'description': 'Active construction area - safety hazard',
        'coordinates': {
          'type': 'Polygon',
          'coordinates': [[
            [80.2650, 13.0750],
            [80.2700, 13.0750],
            [80.2700, 13.0800],
            [80.2650, 13.0800],
            [80.2650, 13.0750]
          ]]
        },
        'restrictionLevel': 'MEDIUM',
        'authorizedPersonnel': ['construction', 'police'],
        'activeFrom': DateTime.now().subtract(Duration(days: 30)),
        'activeTo': DateTime.now().add(Duration(days: 60)),
        'createdBy': 'ADMIN002',
        'createdAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'name': 'Private Beach Resort',
        'description': 'Private property - guests only',
        'coordinates': {
          'type': 'Polygon',
          'coordinates': [[
            [80.2800, 13.0900],
            [80.2850, 13.0900],
            [80.2850, 13.0950],
            [80.2800, 13.0950],
            [80.2800, 13.0900]
          ]]
        },
        'restrictionLevel': 'LOW',
        'authorizedPersonnel': ['guests', 'staff'],
        'activeFrom': DateTime.now().subtract(Duration(days: 100)),
        'activeTo': DateTime.now().add(Duration(days: 200)),
        'createdBy': 'RESORT001',
        'createdAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'name': 'High Crime Area',
        'description': 'Area with increased criminal activity - enhanced security',
        'coordinates': {
          'type': 'Polygon',
          'coordinates': [[
            [80.2400, 13.0600],
            [80.2500, 13.0600],
            [80.2500, 13.0700],
            [80.2400, 13.0700],
            [80.2400, 13.0600]
          ]]
        },
        'restrictionLevel': 'HIGH',
        'authorizedPersonnel': ['police', 'security'],
        'activeFrom': DateTime.now().subtract(Duration(days: 7)),
        'activeTo': DateTime.now().add(Duration(days: 30)),
        'createdBy': 'PL001',
        'createdAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'name': 'Cultural Heritage Site',
        'description': 'Protected archaeological site - limited access',
        'coordinates': {
          'type': 'Polygon',
          'coordinates': [[
            [80.2300, 13.0800],
            [80.2350, 13.0800],
            [80.2350, 13.0850],
            [80.2300, 13.0850],
            [80.2300, 13.0800]
          ]]
        },
        'restrictionLevel': 'MEDIUM',
        'authorizedPersonnel': ['archaeologists', 'tour_guides', 'police'],
        'activeFrom': DateTime.now().subtract(Duration(days: 1000)),
        'activeTo': DateTime.now().add(Duration(days: 1000)),
        'createdBy': 'HERITAGE001',
        'createdAt': DateTime.now(),
      },
    ];

    await restrictedAreas.insertMany(sampleAreas);
  }

  static Future<void> _insertSampleSOSAlerts() async {
    final sampleAlerts = [
      {
        '_id': ObjectId(),
        'digitalId': 'ST12345',
        'deviceId': 'DEV001',
        'alertType': 'EMERGENCY',
        'status': 'ACTIVE',
        'priority': 'HIGH',
        'location': {
          'type': 'Point',
          'coordinates': [80.2707, 13.0827]
        },
        'address': 'Marina Beach, Chennai, Tamil Nadu, India',
        'description': 'Tourist reported feeling unsafe - requesting immediate assistance',
        'emergencyContacts': [
          {'name': 'Jane Doe', 'phone': '+1234567891', 'notified': true}
        ],
        'respondingOfficers': ['PL001'],
        'estimatedResponseTime': 8, // minutes
        'createdAt': DateTime.now().subtract(Duration(minutes: 5)),
        'updatedAt': DateTime.now(),
      },
      {
        '_id': ObjectId(),
        'digitalId': 'ST12346',
        'deviceId': 'DEV002',
        'alertType': 'MEDICAL',
        'status': 'RESOLVED',
        'priority': 'MEDIUM',
        'location': {
          'type': 'Point',
          'coordinates': [80.2750, 13.0850]
        },
        'address': 'Elliots Beach, Besant Nagar, Chennai, Tamil Nadu, India',
        'description': 'Tourist injured while swimming - medical assistance provided',
        'emergencyContacts': [
          {'name': 'Bob Smith', 'phone': '+1234567893', 'notified': true}
        ],
        'respondingOfficers': ['PL002'],
        'medicalPersonnel': ['MEDIC001'],
        'resolution': 'Tourist treated for minor cuts and advised to rest',
        'createdAt': DateTime.now().subtract(Duration(hours: 2)),
        'resolvedAt': DateTime.now().subtract(Duration(minutes: 45)),
        'updatedAt': DateTime.now().subtract(Duration(minutes: 45)),
      },
    ];

    await sosAlerts.insertMany(sampleAlerts);
  }

  static Future<void> _insertSampleEFIRs() async {
    final sampleEFIRs = [
      {
        '_id': ObjectId(),
        'firNumber': 'FIR2024001',
        'complainantDigitalId': 'ST12345',
        'incidentType': 'THEFT',
        'category': 'PROPERTY_CRIME',
        'status': 'UNDER_INVESTIGATION',
        'priority': 'MEDIUM',
        'incidentLocation': {
          'type': 'Point',
          'coordinates': [80.2707, 13.0827]
        },
        'incidentAddress': 'Marina Beach, Chennai, Tamil Nadu, India',
        'incidentDateTime': DateTime.now().subtract(Duration(hours: 6)),
        'description': 'Tourist reported theft of mobile phone and wallet while at the beach. Suspect described as male, approximately 25-30 years old, wearing dark clothing.',
        'stolenItems': [
          {'item': 'iPhone 14', 'value': 80000, 'serialNumber': 'ABC123456'},
          {'item': 'Leather Wallet', 'value': 5000, 'contents': 'Cash, Credit Cards, ID'},
        ],
        'witnesses': [
          {'name': 'Local Vendor', 'phone': '+919876543210', 'statement': 'Saw suspicious person near tourist area'}
        ],
        'investigatingOfficer': 'PL001',
        'assignedStation': 'Marina Police Station',
        'evidenceCollected': ['CCTV footage', 'Witness statements'],
        'filedAt': DateTime.now().subtract(Duration(hours: 5)),
        'lastUpdated': DateTime.now().subtract(Duration(hours: 1)),
        'expectedResolution': DateTime.now().add(Duration(days: 15)),
      },
    ];

    await efirs.insertMany(sampleEFIRs);
  }

  // Helper methods for police dashboard
  static Future<Map<String, dynamic>?> getTouristLocationByDigitalId(String digitalId) async {
    try {
      final location = await deviceLocations.findOne(where.eq('digitalId', digitalId));
      return location;
    } catch (e) {
      print('Error fetching location for $digitalId: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getActiveSOSAlerts() async {
    try {
      final alerts = await sosAlerts.find(where.eq('status', 'ACTIVE')).toList();
      return alerts;
    } catch (e) {
      print('Error fetching SOS alerts: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getRestrictedAreas() async {
    try {
      final areas = await restrictedAreas.find().toList();
      return areas;
    } catch (e) {
      print('Error fetching restricted areas: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getRecentEFIRs() async {
    try {
      final efirsList = await efirs.find(where.sortBy('filedAt', descending: true).limit(10)).toList();
      return efirsList;
    } catch (e) {
      print('Error fetching eFIRs: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getUserByDigitalId(String digitalId) async {
    try {
      final user = await users.findOne(where.eq('digitalId', digitalId));
      return user;
    } catch (e) {
      print('Error fetching user $digitalId: $e');
      return null;
    }
  }

  static Future<void> updateTouristLocation(String digitalId, String deviceId, double latitude, double longitude) async {
    try {
      final locationData = {
        'digitalId': digitalId,
        'deviceId': deviceId,
        'location': {
          'type': 'Point',
          'coordinates': [longitude, latitude]
        },
        'timestamp': DateTime.now(),
        'isEmergency': false,
      };

      await deviceLocations.replaceOne(
        where.eq('digitalId', digitalId).eq('deviceId', deviceId),
        locationData,
        upsert: true,
      );
    } catch (e) {
      print('Error updating location for $digitalId: $e');
    }
  }

  // Get E-FIR reports
  static Future<List<Map<String, dynamic>>> getEFIRReports() async {
    try {
      return await efirs.find().toList();
    } catch (e) {
      print('Error fetching E-FIR reports: $e');
      return [];
    }
  }

  // Get device location by digital ID
  static Future<Map<String, dynamic>?> getDeviceLocationByDigitalId(String digitalId) async {
    try {
      return await deviceLocations.findOne(where.eq('deviceId', digitalId));
    } catch (e) {
      print('Error fetching device location: $e');
      return null;
    }
  }
}