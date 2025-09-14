import 'package:flutter/material.dart';
import '../../services/mongodb_service.dart';

class MongoDBTestScreen extends StatefulWidget {
  @override
  _MongoDBTestScreenState createState() => _MongoDBTestScreenState();
}

class _MongoDBTestScreenState extends State<MongoDBTestScreen> {
  String _status = 'Not connected';
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _locations = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _testMongoDBConnection();
  }

  Future<void> _testMongoDBConnection() async {
    setState(() {
      _isLoading = true;
      _status = 'Connecting to MongoDB...';
    });

    try {
      await MongoDBService.connect();
      setState(() => _status = 'Connected to MongoDB successfully!');
      
      // Fetch some data to verify
      await _fetchData();
    } catch (e) {
      setState(() => _status = 'Failed to connect: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchData() async {
    try {
      final users = await MongoDBService.users.find().toList();
      final locations = await MongoDBService.deviceLocations.find().toList();
      
      setState(() {
        _users = users;
        _locations = locations;
      });
    } catch (e) {
      print('Error fetching data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('MongoDB Test')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Connection Status',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    if (_isLoading)
                      Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 16),
                          Text(_status),
                        ],
                      )
                    else
                      Text(
                        _status,
                        style: TextStyle(
                          color: _status.contains('successfully') ? Colors.green : Colors.red,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Users in Database: ${_users.length}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Expanded(
              flex: 1,
              child: ListView.builder(
                itemCount: _users.length,
                itemBuilder: (context, index) {
                  final user = _users[index];
                  return Card(
                    child: ListTile(
                      title: Text(user['name'] ?? 'Unknown'),
                      subtitle: Text('ID: ${user['digitalId']} | Type: ${user['userType']}'),
                      trailing: user['isVerified'] == true
                          ? Icon(Icons.verified, color: Colors.green)
                          : Icon(Icons.warning, color: Colors.orange),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Device Locations: ${_locations.length}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Expanded(
              flex: 1,
              child: ListView.builder(
                itemCount: _locations.length,
                itemBuilder: (context, index) {
                  final location = _locations[index];
                  final coords = location['location']['coordinates'];
                  return Card(
                    child: ListTile(
                      title: Text('Tourist: ${location['digitalId']}'),
                      subtitle: Text('Lat: ${coords[1]}, Lng: ${coords[0]}'),
                      trailing: Text(location['address'] ?? 'No address'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _fetchData,
        child: Icon(Icons.refresh),
        tooltip: 'Refresh Data',
      ),
    );
  }
}