import 'dart:io';
import 'package:mongo_dart/mongo_dart.dart';

void main() async {
  try {
    print('🚀 Creating smart_tourist_db database...');
    
    // Connect to MongoDB
    final db = await Db.create('mongodb://localhost:27017/smart_tourist_db');
    await db.open();
    print('✅ Connected to MongoDB');
    
    // Create collections with sample data
    await createUsers(db);
    await createDevices(db);
    await createDeviceLocations(db);
    await createRestrictedAreas(db);
    await createSosAlerts(db);
    await createEfirs(db);
    
    await db.close();
    print('🎉 Database created successfully!');
    print('📍 Check MongoDB Compass for "smart_tourist_db" database');
  } catch (e) {
    print('❌ Error: $e');
    exit(1);
  }
}

Future<void> createUsers(Db db) async {
  final collection = db.collection('users');
  await collection.drop();
  
  await collection.insertMany([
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
    {
      'digitalId': 'PL001',
      'name': 'Officer Johnson',
      'email': 'officer.johnson@police.gov',
      'phone': '+1234567894',
      'userType': 'police',
      'badgeNumber': 'BADGE001',
      'department': 'Tourist Safety Division',
      'isVerified': true,
      'createdAt': DateTime.now(),
    }
  ]);
  print('✅ Users collection created');
}

Future<void> createDevices(Db db) async {
  final collection = db.collection('devices');
  await collection.drop();
  
  await collection.insertMany([
    {
      'deviceId': 'ST12345',
      'userId': 'ST12345',
      'deviceType': 'Mobile',
      'deviceModel': 'iPhone 14',
      'osVersion': 'iOS 16.0',
      'appVersion': '1.0.0',
      'isActive': true,
      'lastSeen': DateTime.now(),
      'batteryLevel': 85,
      'registeredAt': DateTime.now(),
    },
    {
      'deviceId': 'ST12346',
      'userId': 'ST12346',
      'deviceType': 'Mobile',
      'deviceModel': 'Samsung Galaxy S23',
      'osVersion': 'Android 13',
      'appVersion': '1.0.0',
      'isActive': true,
      'lastSeen': DateTime.now(),
      'batteryLevel': 72,
      'registeredAt': DateTime.now(),
    }
  ]);
  print('✅ Devices collection created');
}

Future<void> createDeviceLocations(Db db) async {
  final collection = db.collection('devicelocations');
  await collection.drop();
  
  await collection.insertMany([
    {
      'deviceId': 'ST12345',
      'userId': 'ST12345',
      'latitude': 40.7128,
      'longitude': -74.0060,
      'accuracy': 5.0,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'locationName': 'Times Square, New York',
      'speed': 0.0,
      'heading': 0.0,
      'address': '1 Times Square, New York, NY 10036',
    },
    {
      'deviceId': 'ST12346',
      'userId': 'ST12346',
      'latitude': 40.7589,
      'longitude': -73.9851,
      'accuracy': 8.0,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'locationName': 'Central Park, New York',
      'speed': 1.2,
      'heading': 45.0,
      'address': 'Central Park, New York, NY',
    }
  ]);
  print('✅ Device Locations collection created');
}

Future<void> createRestrictedAreas(Db db) async {
  final collection = db.collection('restrictedareas');
  await collection.drop();
  
  await collection.insertMany([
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
    {
      'areaId': 'RA002',
      'name': 'Construction Zone',
      'coordinates': [
        {'lat': 40.7500, 'lng': -73.9850},
        {'lat': 40.7510, 'lng': -73.9860},
        {'lat': 40.7490, 'lng': -73.9870},
        {'lat': 40.7480, 'lng': -73.9840}
      ],
      'restrictionLevel': 'Medium',
      'description': 'Construction work in progress, limited access',
      'activeFrom': '00:00',
      'activeTo': '23:59',
      'createdAt': DateTime.now(),
    }
  ]);
  print('✅ Restricted Areas collection created');
}

Future<void> createSosAlerts(Db db) async {
  final collection = db.collection('sosalerts');
  await collection.drop();
  
  await collection.insertMany([
    {
      'alertId': 'SOS001',
      'userId': 'ST12345',
      'deviceId': 'ST12345',
      'latitude': 40.7128,
      'longitude': -74.0060,
      'alertType': 'Emergency',
      'message': 'Need immediate medical assistance',
      'timestamp': DateTime.now(),
      'status': 'Active',
      'priority': 'High',
      'respondedBy': null,
      'responseTime': null,
    },
    {
      'alertId': 'SOS002',
      'userId': 'ST12346',
      'deviceId': 'ST12346',
      'latitude': 40.7589,
      'longitude': -73.9851,
      'alertType': 'Safety',
      'message': 'Feeling unsafe, need police assistance',
      'timestamp': DateTime.now().subtract(Duration(hours: 1)),
      'status': 'Resolved',
      'priority': 'Medium',
      'respondedBy': 'PL001',
      'responseTime': DateTime.now().subtract(Duration(minutes: 45)),
    }
  ]);
  print('✅ SOS Alerts collection created');
}

Future<void> createEfirs(Db db) async {
  final collection = db.collection('efirs');
  await collection.drop();
  
  await collection.insertMany([
    {
      'firId': 'FIR001',
      'reportedBy': 'ST12345',
      'incidentType': 'Theft',
      'description': 'Mobile phone and wallet stolen while at tourist attraction',
      'location': 'Statue of Liberty',
      'latitude': 40.6892,
      'longitude': -74.0445,
      'timestamp': DateTime.now().subtract(Duration(hours: 2)),
      'status': 'Filed',
      'assignedOfficer': 'PL001',
      'priority': 'Medium',
      'evidenceUrls': [],
    },
    {
      'firId': 'FIR002',
      'reportedBy': 'ST12346',
      'incidentType': 'Harassment',
      'description': 'Verbal harassment by street vendor',
      'location': 'Brooklyn Bridge',
      'latitude': 40.7061,
      'longitude': -73.9969,
      'timestamp': DateTime.now().subtract(Duration(days: 1)),
      'status': 'Under Investigation',
      'assignedOfficer': 'PL002',
      'priority': 'Low',
      'evidenceUrls': [],
    }
  ]);
  print('✅ E-FIRs collection created');
}