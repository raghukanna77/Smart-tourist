import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/mock_data_service.dart';

class PoliceMapScreen extends StatefulWidget {
  const PoliceMapScreen({super.key});

  @override
  State<PoliceMapScreen> createState() => _PoliceMapScreenState();
}

class _PoliceMapScreenState extends State<PoliceMapScreen> {
  final MockDataService _mockDataService = MockDataService();
  late MapController _mapController;
  
  // Police station location (Coimbatore Police HQ, India)
  final LatLng policeLocation = const LatLng(11.0168, 76.9558);
  
  List<Map<String, dynamic>> _tourists = [];
  List<Map<String, dynamic>> _sosAlerts = [];
  List<Map<String, dynamic>> _restrictedAreas = [];
  List<Marker> _mapMarkers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _loadMapData();
  }

  Future<void> _loadMapData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final results = await Future.wait([
        _mockDataService.getTourists(),
        _mockDataService.getSOSAlerts(),
        _mockDataService.getRestrictedAreas(),
      ]);

      setState(() {
        _tourists = results[0] as List<Map<String, dynamic>>;
        _sosAlerts = results[1] as List<Map<String, dynamic>>;
        _restrictedAreas = results[2] as List<Map<String, dynamic>>;
        _isLoading = false;
      });

      _updateMapMarkers();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error loading map data: $e', isError: true);
    }
  }

  void _updateMapMarkers() {
    List<Marker> markers = [];

    // Add police station marker
    markers.add(
      Marker(
        point: policeLocation,
        width: 60,
        height: 60,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.local_police,
            size: 30,
            color: Colors.white,
          ),
        ),
      ),
    );

    // Add tourist markers
    for (var tourist in _tourists) {
      final location = tourist['location'];
      if (location != null) {
        final status = tourist['status'];
        final color = status == 'verified' ? Colors.green : Colors.orange;
        
        markers.add(
          Marker(
            point: LatLng(location['latitude'], location['longitude']),
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () => _showTouristInfo(tourist),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_pin_circle,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      }
    }

    // Add SOS alert markers
    for (var alert in _sosAlerts) {
      if (alert['status'] == 'active') {
        final location = alert['location'];
        markers.add(
          Marker(
            point: LatLng(location['latitude'], location['longitude']),
            width: 60,
            height: 60,
            child: GestureDetector(
              onTap: () => _showSOSInfo(alert),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.5),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emergency,
                  size: 35,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      }
    }

    // Add restricted area markers
    for (var area in _restrictedAreas) {
      if (area['status'] == 'active') {
        final coords = area['coordinates']['center'];
        final alertLevel = area['alertLevel'];
        Color color = alertLevel == 'high' ? Colors.red : 
                      alertLevel == 'medium' ? Colors.orange : Colors.yellow;
        
        markers.add(
          Marker(
            point: LatLng(coords['latitude'], coords['longitude']),
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () => _showRestrictedAreaInfo(area),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.warning,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      }
    }

    setState(() {
      _mapMarkers = markers;
    });
  }

  void _showTouristInfo(Map<String, dynamic> tourist) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.person, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Text(tourist['name'] ?? 'Tourist'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${tourist['id']}'),
            Text('Nationality: ${tourist['nationality']}'),
            Text('Status: ${tourist['status']}'),
            Text('Phone: ${tourist['phone']}'),
            const SizedBox(height: 8),
            Text('Location: ${tourist['location']['address']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _trackLocation(LatLng(
                tourist['location']['latitude'],
                tourist['location']['longitude'],
              ));
            },
            child: const Text('Track'),
          ),
        ],
      ),
    );
  }

  void _showSOSInfo(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.emergency, color: Colors.red),
            const SizedBox(width: 8),
            const Text('SOS Alert'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tourist: ${alert['touristName']}'),
            Text('ID: ${alert['touristId']}'),
            Text('Type: ${alert['type']}'),
            Text('Priority: ${alert['priority']}'),
            const SizedBox(height: 8),
            Text('Description: ${alert['description']}'),
            Text('Location: ${alert['location']['address']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _respondToSOS(alert);
            },
            icon: const Icon(Icons.directions_run),
            label: const Text('Respond'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          ),
        ],
      ),
    );
  }

  void _showRestrictedAreaInfo(Map<String, dynamic> area) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange.shade700),
            const SizedBox(width: 8),
            Text(area['name'] ?? 'Restricted Area'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Alert Level: ${area['alertLevel']}'),
            Text('Status: ${area['status']}'),
            const SizedBox(height: 8),
            Text('Reason: ${area['reason']}'),
            Text('Tourists in area: ${area['touristsInArea']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _trackLocation(LatLng location) {
    _mapController.move(location, 16.0);
    _showSnackBar('Tracking location on map');
  }

  void _respondToSOS(Map<String, dynamic> alert) {
    _showSnackBar('Emergency response dispatched to ${alert['touristName']}!');
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Police Dashboard - Live Map"),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadMapData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Map Data',
          ),
          IconButton(
            onPressed: () {
              _mapController.move(policeLocation, 13.0);
            },
            icon: const Icon(Icons.home),
            tooltip: 'Police Station',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Statistics bar
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.blue.shade50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatChip('Tourists', _tourists.length, Colors.green),
                      _buildStatChip('SOS Alerts', 
                        _sosAlerts.where((a) => a['status'] == 'active').length, 
                        Colors.red),
                      _buildStatChip('Restricted Areas', 
                        _restrictedAreas.where((a) => a['status'] == 'active').length, 
                        Colors.orange),
                    ],
                  ),
                ),
                // Map
                Expanded(
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: policeLocation, // Always start in India
                      initialZoom: 13,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                        subdomains: const ['a', 'b', 'c'],
                        userAgentPackageName: 'com.smart_tourist.app',
                      ),
                      MarkerLayer(markers: _mapMarkers),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "refresh",
            onPressed: _loadMapData,
            backgroundColor: Colors.blue,
            child: const Icon(Icons.refresh, color: Colors.white),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: "home",
            onPressed: () {
              _mapController.move(policeLocation, 13.0);
            },
            backgroundColor: Colors.green,
            child: const Icon(Icons.home, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: color.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }
}