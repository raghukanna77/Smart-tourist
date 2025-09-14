import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/police_station_service.dart';

class PoliceRoutingDemoScreen extends StatefulWidget {
  @override
  State<PoliceRoutingDemoScreen> createState() => _PoliceRoutingDemoScreenState();
}

class _PoliceRoutingDemoScreenState extends State<PoliceRoutingDemoScreen> {
  LatLng? _selectedLocation;
  Map<String, dynamic>? _nearestStation;
  bool _isCalculating = false;
  
  final List<Map<String, dynamic>> _demoLocations = [
    {
      'name': 'Gateway of India',
      'location': LatLng(18.9220, 72.8347),
      'description': 'Popular tourist attraction',
    },
    {
      'name': 'Marine Drive',
      'location': LatLng(18.9434, 72.8241),
      'description': 'Scenic waterfront',
    },
    {
      'name': 'Juhu Beach',
      'location': LatLng(19.0896, 72.8261),
      'description': 'Famous beach destination',
    },
    {
      'name': 'Bandra Worli Sea Link',
      'location': LatLng(19.0330, 72.8258),
      'description': 'Cable-stayed bridge',
    },
    {
      'name': 'CST Railway Station',
      'location': LatLng(18.9398, 72.8355),
      'description': 'Major railway hub',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Police Station Routing Demo'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Control Panel
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SOS Alert Routing Demonstration',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Tap any location on the map or select a demo location to see which police station would respond to an SOS alert.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                SizedBox(height: 12),
                
                // Demo Location Buttons
                Wrap(
                  spacing: 8,
                  children: _demoLocations.map((location) {
                    return ElevatedButton(
                      onPressed: () => _selectLocation(location['location']),
                      child: Text(location['name']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    );
                  }).toList(),
                ),
                
                if (_isCalculating) ...[
                  SizedBox(height: 12),
                  Row(
                    children: [
                      CircularProgressIndicator(strokeWidth: 2),
                      SizedBox(width: 12),
                      Text('Finding nearest police station...'),
                    ],
                  ),
                ],
                
                if (_nearestStation != null) ...[
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.local_police, color: Colors.blue),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Nearest Police Station',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        _buildInfoRow('Station', _nearestStation!['name']),
                        _buildInfoRow('Officer', _nearestStation!['officerInCharge']),
                        _buildInfoRow('Distance', '${_nearestStation!['distanceKm']?.toStringAsFixed(2)} km'),
                        _buildInfoRow('ETA', '${_nearestStation!['estimatedResponseTimeMinutes']} minutes'),
                        _buildInfoRow('Contact', _nearestStation!['contactNumber']),
                        
                        if (_nearestStation!['outsideJurisdiction'] == true) ...[
                          SizedBox(height: 8),
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.warning, color: Colors.orange, size: 20),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Outside normal jurisdiction - backup station assigned',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          // Map
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                center: LatLng(19.0760, 72.8777), // Mumbai center
                zoom: 11.0,
                onTap: (tapPosition, point) => _selectLocation(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.smart_tourist',
                ),
                
                // Police stations
                MarkerLayer(
                  markers: [
                    ...PoliceStationService.getAllPoliceStations().map((station) {
                      final isNearest = _nearestStation != null && 
                          station['stationId'] == _nearestStation!['stationId'];
                      
                      return Marker(
                        width: 60.0,
                        height: 60.0,
                        point: LatLng(station['latitude'], station['longitude']),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isNearest ? Colors.red : Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(
                            Icons.local_police,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      );
                    }).toList(),
                    
                    // Selected location marker
                    if (_selectedLocation != null)
                      Marker(
                        width: 60.0,
                        height: 60.0,
                        point: _selectedLocation!,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(
                            Icons.emergency,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                  ],
                ),
                
                // Coverage areas for police stations
                CircleLayer(
                  circles: PoliceStationService.getAllPoliceStations().map((station) {
                    final isNearest = _nearestStation != null && 
                        station['stationId'] == _nearestStation!['stationId'];
                    
                    return CircleMarker(
                      point: LatLng(station['latitude'], station['longitude']),
                      radius: station['coverageRadiusKm'] * 1000, // Convert to meters
                      color: (isNearest ? Colors.red : Colors.blue).withOpacity(0.1),
                      borderColor: isNearest ? Colors.red : Colors.blue,
                      borderStrokeWidth: isNearest ? 3 : 1,
                    );
                  }).toList(),
                ),
                
                // Route line if location is selected
                if (_selectedLocation != null && _nearestStation != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [
                          _selectedLocation!,
                          LatLng(_nearestStation!['latitude'], _nearestStation!['longitude']),
                        ],
                        strokeWidth: 3.0,
                        color: Colors.red,
                        isDotted: true,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.all(16),
        color: Colors.blue.shade50,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _buildLegendItem(Colors.blue, 'Police Stations'),
                SizedBox(width: 16),
                _buildLegendItem(Colors.red, 'Responding Station'),
                SizedBox(width: 16),
                _buildLegendItem(Colors.orange, 'SOS Location'),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'This demonstrates how SOS alerts are automatically routed to the nearest police station based on tourist location.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text('$label:', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12)),
          ),
          Expanded(child: Text(value, style: TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  void _selectLocation(LatLng location) {
    setState(() {
      _selectedLocation = location;
      _isCalculating = true;
      _nearestStation = null;
    });

    // Simulate calculation delay
    Future.delayed(Duration(milliseconds: 1000), () {
      final nearest = PoliceStationService.findNearestPoliceStation(
        location.latitude,
        location.longitude,
      );

      setState(() {
        _nearestStation = nearest;
        _isCalculating = false;
      });
    });
  }
}