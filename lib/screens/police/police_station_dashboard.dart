import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import '../../services/police_station_service.dart';

class PoliceStationDashboard extends StatefulWidget {
  final String stationId;
  final String stationName;
  final String officerName;

  const PoliceStationDashboard({
    Key? key,
    required this.stationId,
    required this.stationName,
    required this.officerName,
  }) : super(key: key);

  @override
  State<PoliceStationDashboard> createState() => _PoliceStationDashboardState();
}

class _PoliceStationDashboardState extends State<PoliceStationDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _stationAlerts = [];
  Map<String, dynamic>? _stationInfo;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadStationData();
    
    // Auto-refresh every 30 seconds
    Timer.periodic(Duration(seconds: 30), (timer) {
      if (mounted) _loadStationData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStationData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Get station information
      final stationInfo = PoliceStationService.getPoliceStationById(widget.stationId);
      
      // Get active alerts for this station
      final alerts = await PoliceStationService.getAlertsForStation(widget.stationId);

      setState(() {
        _stationInfo = stationInfo;
        _stationAlerts = alerts;
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _error = 'Failed to load station data: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.stationName),
            Text(
              'Officer: ${widget.officerName}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadStationData,
          ),
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications),
                onPressed: () => _tabController.animateTo(0),
              ),
              if (_stationAlerts.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: BoxConstraints(minWidth: 14, minHeight: 14),
                    child: Text(
                      '${_stationAlerts.length}',
                      style: TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(icon: Icon(Icons.warning), text: 'Active Alerts'),
            Tab(icon: Icon(Icons.map), text: 'Area Map'),
            Tab(icon: Icon(Icons.info), text: 'Station Info'),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, size: 64, color: Colors.red),
                      SizedBox(height: 16),
                      Text(_error!),
                      SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadStationData,
                        child: Text('Retry'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActiveAlertsTab(),
                    _buildAreaMapTab(),
                    _buildStationInfoTab(),
                  ],
                ),
    );
  }

  Widget _buildActiveAlertsTab() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Active Emergency Alerts (${_stationAlerts.length})',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _loadStationData,
              icon: Icon(Icons.refresh),
              label: Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        
        if (_stationAlerts.isEmpty)
          Center(
            child: Column(
              children: [
                SizedBox(height: 40),
                Icon(Icons.check_circle, size: 80, color: Colors.green),
                SizedBox(height: 16),
                Text(
                  'No Active Emergency Alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'All clear in your jurisdiction',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          )
        else
          ..._stationAlerts.map((alert) => _buildAlertCard(alert)).toList(),
      ],
    );
  }

  Widget _buildAlertCard(Map<String, dynamic> alert) {
    final priorityColor = _getPriorityColor(alert['priority']);
    final location = alert['location'] ?? {};
    
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: priorityColor, width: 4)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.emergency, color: priorityColor),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert['emergencyType'] ?? 'Emergency',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text('Alert ID: ${alert['alertId']}'),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priorityColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      alert['priority'] ?? 'High',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 12),
              
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Tourist', alert['touristName'] ?? 'Unknown'),
                        _buildInfoRow('Tourist ID', alert['touristId'] ?? 'Unknown'),
                        _buildInfoRow('Time', _formatTime(alert['timestamp'])),
                        _buildInfoRow('Distance', '${alert['routedToStation']?['distanceKm']?.toStringAsFixed(1) ?? '0'} km'),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _respondToAlert(alert),
                        icon: Icon(Icons.directions_car),
                        label: Text('Respond'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _viewOnMap(alert),
                        icon: Icon(Icons.map),
                        label: Text('View Location'),
                      ),
                    ],
                  ),
                ],
              ),
              
              if (alert['additionalInfo'] != null) ...[
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Additional Information:', 
                           style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text(alert['additionalInfo']),
                    ],
                  ),
                ),
              ],
              
              if (alert['responseTeam'] != null || alert['estimatedArrival'] != null) ...[
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Response Status:', 
                           style: TextStyle(fontWeight: FontWeight.bold)),
                      if (alert['responseTeam'] != null)
                        Text('Team: ${alert['responseTeam']}'),
                      if (alert['estimatedArrival'] != null)
                        Text('ETA: ${alert['estimatedArrival']}'),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:', style: TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildAreaMapTab() {
    if (_stationInfo == null) {
      return Center(child: Text('Station information not available'));
    }

    return FlutterMap(
      options: MapOptions(
        center: LatLng(_stationInfo!['latitude'], _stationInfo!['longitude']),
        zoom: 13.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.smart_tourist',
        ),
        MarkerLayer(
          markers: [
            // Police station marker
            Marker(
              width: 80.0,
              height: 80.0,
              point: LatLng(_stationInfo!['latitude'], _stationInfo!['longitude']),
              child: Container(
                child: Icon(
                  Icons.local_police,
                  color: Colors.blue,
                  size: 40,
                ),
              ),
            ),
            // Alert markers
            ..._stationAlerts.map((alert) {
              final location = alert['location'] ?? {};
              if (location['latitude'] != null && location['longitude'] != null) {
                return Marker(
                  width: 80.0,
                  height: 80.0,
                  point: LatLng(location['latitude'], location['longitude']),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _getPriorityColor(alert['priority']),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.emergency,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                );
              }
              return Marker(
                width: 0,
                height: 0,
                point: LatLng(0, 0),
                child: Container(),
              );
            }).toList(),
          ],
        ),
        // Coverage area circle
        CircleLayer(
          circles: [
            CircleMarker(
              point: LatLng(_stationInfo!['latitude'], _stationInfo!['longitude']),
              radius: _stationInfo!['coverageRadiusKm'] * 1000, // Convert to meters
              color: Colors.blue.withOpacity(0.2),
              borderColor: Colors.blue,
              borderStrokeWidth: 2,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStationInfoTab() {
    if (_stationInfo == null) {
      return Center(child: Text('Station information not available'));
    }

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Station Information',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                _buildInfoRow('Station ID', _stationInfo!['stationId']),
                _buildInfoRow('Name', _stationInfo!['name']),
                _buildInfoRow('Address', _stationInfo!['address']),
                _buildInfoRow('Jurisdiction', _stationInfo!['jurisdiction']),
                _buildInfoRow('Contact', _stationInfo!['contactNumber']),
                _buildInfoRow('Officer in Charge', _stationInfo!['officerInCharge']),
                _buildInfoRow('Coverage Radius', '${_stationInfo!['coverageRadiusKm']} km'),
              ],
            ),
          ),
        ),
        
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Response Teams',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                ...(_stationInfo!['responseTeams'] as List).map((team) => 
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.group, size: 20),
                        SizedBox(width: 8),
                        Text(team),
                      ],
                    ),
                  ),
                ).toList(),
              ],
            ),
          ),
        ),
        
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Facilities',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                ...(_stationInfo!['facilities'] as List).map((facility) => 
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 20),
                        SizedBox(width: 8),
                        Text(facility),
                      ],
                    ),
                  ),
                ).toList(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'critical':
        return Colors.red.shade700;
      case 'high':
        return Colors.orange.shade600;
      case 'medium':
        return Colors.yellow.shade600;
      case 'low':
        return Colors.green.shade600;
      default:
        return Colors.orange.shade600;
    }
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    
    try {
      DateTime dateTime;
      if (timestamp is String) {
        dateTime = DateTime.parse(timestamp);
      } else {
        dateTime = timestamp;
      }
      
      final now = DateTime.now();
      final difference = now.difference(dateTime);
      
      if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else {
        return '${dateTime.day}/${dateTime.month} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return 'Unknown';
    }
  }

  void _respondToAlert(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Respond to Alert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Responding to Alert ID: ${alert['alertId']}'),
            SizedBox(height: 16),
            Text('Select response team:'),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(border: OutlineInputBorder()),
              items: (_stationInfo!['responseTeams'] as List).map<DropdownMenuItem<String>>((team) {
                return DropdownMenuItem<String>(value: team.toString(), child: Text(team.toString()));
              }).toList(),
              onChanged: (value) {
                // Update alert with response team
                PoliceStationService.updateSOSAlertStatus(
                  alertId: alert['alertId'],
                  newStatus: 'Responded',
                  responseTeam: value,
                  estimatedArrival: '10 minutes',
                );
                
                Navigator.pop(context);
                _loadStationData();
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Response team $value dispatched')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _viewOnMap(Map<String, dynamic> alert) {
    _tabController.animateTo(1);
  }
}