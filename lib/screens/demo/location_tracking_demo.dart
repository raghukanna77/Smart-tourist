import 'package:flutter/material.dart';
import 'dart:async';
import '../../services/mongodb_service.dart';

class LocationTrackingDemo extends StatefulWidget {
  @override
  _LocationTrackingDemoState createState() => _LocationTrackingDemoState();
}

class _LocationTrackingDemoState extends State<LocationTrackingDemo> {
  List<Map<String, dynamic>> _locationHistory = [];
  Timer? _refreshTimer;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _initializeDemo();
    // Refresh location data every 5 seconds
    _refreshTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      _loadLocationData();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeDemo() async {
    try {
      await MongoDBService.connect();
      setState(() => _isConnected = true);
      await _loadLocationData();
    } catch (e) {
      setState(() => _isConnected = false);
      print('Error connecting to MongoDB: $e');
    }
  }

  Future<void> _loadLocationData() async {
    if (!_isConnected) return;
    
    try {
      final locations = await MongoDBService.deviceLocations
          .find()
          .toList();
      
      // Sort by timestamp (newest first)
      locations.sort((a, b) {
        final aTime = a['timestamp'] as int? ?? 0;
        final bTime = b['timestamp'] as int? ?? 0;
        return bTime.compareTo(aTime);
      });
      
      setState(() {
        _locationHistory = locations.take(10).toList();
      });
    } catch (e) {
      print('Error loading location data: $e');
    }
  }

  Future<void> _simulateLocationUpdate() async {
    if (!_isConnected) return;

    // Simulate a tourist moving around Marina Beach area
    final double baseLat = 13.0827;
    final double baseLng = 80.2707;
    final double randomLat = baseLat + (DateTime.now().millisecondsSinceEpoch % 100) / 100000;
    final double randomLng = baseLng + (DateTime.now().millisecondsSinceEpoch % 100) / 100000;

    try {
      await MongoDBService.updateTouristLocation(
        'ST12345',
        'DEV001',
        randomLat,
        randomLng,
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location updated: $randomLat, $randomLng'),
          backgroundColor: Colors.green,
        ),
      );
      
      await _loadLocationData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating location: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Location Tracking Demo'),
        backgroundColor: Colors.blue.shade900,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadLocationData,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Connection Status
            Card(
              color: _isConnected ? Colors.green.shade50 : Colors.red.shade50,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _isConnected ? Icons.check_circle : Icons.error,
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                    SizedBox(width: 12),
                    Text(
                      _isConnected ? 'Connected to MongoDB' : 'Not connected to MongoDB',
                      style: TextStyle(
                        color: _isConnected ? Colors.green.shade800 : Colors.red.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Simulate Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isConnected ? _simulateLocationUpdate : null,
                icon: Icon(Icons.location_on),
                label: Text('Simulate Tourist Location Update'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: EdgeInsets.all(16),
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Location History
            Text(
              'Location History (Police View)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'This shows what police see in their database:',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            
            SizedBox(height: 12),
            
            Expanded(
              child: _locationHistory.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_off, size: 64, color: Colors.grey),
                          Text('No location data available'),
                          Text('Click the button above to simulate location updates'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _locationHistory.length,
                      itemBuilder: (context, index) {
                        final location = _locationHistory[index];
                        final coords = location['location']['coordinates'];
                        final timestamp = location['timestamp'] ?? DateTime.now();
                        
                        return Card(
                          margin: EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue,
                              child: Icon(Icons.person_pin_circle, color: Colors.white),
                            ),
                            title: Text('Tourist: ${location['digitalId']}'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Device: ${location['deviceId']}'),
                                Text('Lat: ${coords[1].toStringAsFixed(6)}'),
                                Text('Lng: ${coords[0].toStringAsFixed(6)}'),
                                Text('Time: ${timestamp.toString().split('.')[0]}'),
                              ],
                            ),
                            trailing: Icon(
                              Icons.visibility,
                              color: Colors.green,
                              size: 20,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadLocationData,
        child: Icon(Icons.refresh),
        tooltip: 'Refresh Location Data',
      ),
    );
  }
}