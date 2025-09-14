import 'dart:io';
import 'package:mongo_dart/mongo_dart.dart';

void main() async {
  print('🔍 Testing MongoDB connection...');
  
  try {
    // Test connection
    final db = await Db.create('mongodb://localhost:27017/smart_tourist_db');
    await db.open();
    print('✅ Successfully connected to MongoDB');
    
    // Test collections
    final collections = await db.getCollectionNames();
    print('📊 Available collections: $collections');
    
    // Test users collection
    final usersCollection = db.collection('users');
    final userCount = await usersCollection.count();
    print('👥 Users in database: $userCount');
    
    // Test device locations
    final locationsCollection = db.collection('devicelocations');
    final locationCount = await locationsCollection.count();
    print('📍 Device locations in database: $locationCount');
    
    await db.close();
    print('🎉 MongoDB test completed successfully!');
    
  } catch (e) {
    print('❌ MongoDB connection failed: $e');
    print('');
    print('🔧 Troubleshooting steps:');
    print('1. Make sure MongoDB is running: Run "mongod" in terminal');
    print('2. Check if MongoDB service is started');
    print('3. Verify localhost:27017 is accessible');
    print('4. Run: dart run scripts/create_database.dart');
    exit(1);
  }
}