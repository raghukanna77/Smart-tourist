import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../services/mock_data_service.dart';

class PoliceDashboardScreen extends StatefulWidget {
  const PoliceDashboardScreen({Key? key}) : super(key: key);

  @override
  State<PoliceDashboardScreen> createState() => _PoliceDashboardScreenState();
}

class _PoliceDashboardScreenState extends State<PoliceDashboardScreen> with TickerProviderStateMixin {
  final MockDataService _mockDataService = MockDataService();
  final TextEditingController _searchController = TextEditingController();
  
  late TabController _tabController;
  late MapController _mapController;
  
  // Data streams and subscriptions
  StreamSubscription? _touristsSubscription;
  StreamSubscription? _sosSubscription;
  
  // Data lists
  List<Map<String, dynamic>> _tourists = [];
  List<Map<String, dynamic>> _sosAlerts = [];
  List<Map<String, dynamic>> _efirs = [];
  List<Map<String, dynamic>> _restrictedAreas = [];
  List<Map<String, dynamic>> _deviceLocations = [];
  Map<String, dynamic> _dashboardStats = {};
  
  // UI state
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedTabIndex = 0;
  
  // Location state
  LatLng? _policeLocation;
  bool _locationPermissionGranted = false;
  bool _locationServiceEnabled = false;
  String? _locationError;
  
  // Map state
  LatLng _mapCenter = const LatLng(40.7589, -73.9851); // Default fallback
  List<Marker> _mapMarkers = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _mapController = MapController();
    _initializePoliceLocation();
    _initializeDashboard();
    _startRealTimeUpdates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    _touristsSubscription?.cancel();
    _sosSubscription?.cancel();
    super.dispose();
  }

  // Initialize police GPS location
  Future<void> _initializePoliceLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationServiceEnabled = false;
          _locationError = 'Location services are disabled. Please enable location services.';
        });
        return;
      }

      setState(() {
        _locationServiceEnabled = true;
      });

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationPermissionGranted = false;
            _locationError = 'Location required to load dashboard map.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationPermissionGranted = false;
          _locationError = 'Location permission permanently denied. Please enable location in app settings.';
        });
        return;
      }

      setState(() {
        _locationPermissionGranted = true;
      });

      // Get current police location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _policeLocation = LatLng(position.latitude, position.longitude);
        _mapCenter = _policeLocation!;
        _locationError = null;
      });

      // Move map to police location
      _mapController.move(_policeLocation!, 15.0);
      
      // Update map markers
      _updateMapMarkers();

    } catch (e) {
      setState(() {
        _locationError = 'Failed to get police location: $e';
      });
    }
  }

  // Initialize dashboard data
  Future<void> _initializeDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load all data in parallel
      final results = await Future.wait([
        _mockDataService.getTourists(),
        _mockDataService.getSOSAlerts(),
        _mockDataService.getEFIRs(),
        _mockDataService.getRestrictedAreas(),
        _mockDataService.getDeviceLocations(),
        _mockDataService.getDashboardStats(),
      ]);

      setState(() {
        _tourists = results[0] as List<Map<String, dynamic>>;
        _sosAlerts = results[1] as List<Map<String, dynamic>>;
        _efirs = results[2] as List<Map<String, dynamic>>;
        _restrictedAreas = results[3] as List<Map<String, dynamic>>;
        _deviceLocations = results[4] as List<Map<String, dynamic>>;
        _dashboardStats = results[5] as Map<String, dynamic>;
        _isLoading = false;
      });

      _updateMapMarkers();
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load dashboard data: $e';
        _isLoading = false;
      });
    }
  }

  // Start real-time updates
  void _startRealTimeUpdates() {
    _touristsSubscription = _mockDataService.getTouristsStream().listen((tourists) {
      setState(() {
        _tourists = tourists;
      });
      _updateMapMarkers();
    });

    _sosSubscription = _mockDataService.getSOSAlertsStream().listen((alerts) {
      setState(() {
        _sosAlerts = alerts;
      });
      _updateMapMarkers();
    });
  }

  // Update map markers
  void _updateMapMarkers() {
    List<Marker> markers = [];

    // Add police location marker (blue)
    if (_policeLocation != null) {
      markers.add(
        Marker(
          point: _policeLocation!,
          child: _buildPoliceMarker(),
        ),
      );
    }

    // Add tourist markers
    for (var tourist in _tourists) {
      final location = tourist['location'];
      markers.add(
        Marker(
          point: LatLng(location['latitude'], location['longitude']),
          child: _buildTouristMarker(tourist),
        ),
      );
    }

    // Add SOS alert markers
    for (var alert in _sosAlerts) {
      if (alert['status'] == 'active') {
        final location = alert['location'];
        markers.add(
          Marker(
            point: LatLng(location['latitude'], location['longitude']),
            child: _buildSOSMarker(alert),
          ),
        );
      }
    }

    // Add restricted area markers
    for (var area in _restrictedAreas) {
      if (area['status'] == 'active') {
        final coords = area['coordinates']['center'];
        markers.add(
          Marker(
            point: LatLng(coords['latitude'], coords['longitude']),
            child: _buildRestrictedAreaMarker(area),
          ),
        );
      }
    }

    setState(() {
      _mapMarkers = markers;
    });
  }
  // Build marker widgets
  Widget _buildTouristMarker(Map<String, dynamic> tourist) {
    final status = tourist['status'];
    final color = status == 'verified' ? Colors.green : Colors.orange;
    
    return GestureDetector(
      onTap: () => _showTouristDetails(tourist),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.9),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.person_pin_circle,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildSOSMarker(Map<String, dynamic> alert) {
    return GestureDetector(
      onTap: () => _showSOSDetails(alert),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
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
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }

  Widget _buildRestrictedAreaMarker(Map<String, dynamic> area) {
    final alertLevel = area['alertLevel'];
    Color color = alertLevel == 'high' ? Colors.red : 
                  alertLevel == 'medium' ? Colors.orange : Colors.yellow;
    
    return GestureDetector(
      onTap: () => _showRestrictedAreaDetails(area),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.8),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const Icon(
          Icons.warning,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildPoliceMarker() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.blue.shade700.withOpacity(0.9),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.4),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(
        Icons.local_police,
        color: Colors.white,
        size: 28,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('🚔 Smart Tourist Police Monitoring System'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, '/police-map');
            },
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Open Full Map View',
          ),
          IconButton(
            onPressed: _initializeDashboard,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.map), text: 'Live Map'),
            Tab(icon: Icon(Icons.emergency), text: 'SOS Alerts'),
            Tab(icon: Icon(Icons.group), text: 'Tourists'),
            Tab(icon: Icon(Icons.description), text: 'E-FIRs'),
            Tab(icon: Icon(Icons.warning), text: 'Restricted'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _initializeDashboard,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    _buildDashboardStats(),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildLiveMapTab(),
                          _buildSOSAlertsTab(),
                          _buildTouristsTab(),
                          _buildEFIRsTab(),
                          _buildRestrictedAreasTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  // Dashboard Statistics Overview
  Widget _buildDashboardStats() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          _buildStatCard('Tourists', _dashboardStats['totalTourists'] ?? 0, Icons.group, Colors.green),
          _buildStatCard('SOS Alerts', _dashboardStats['activeSOS'] ?? 0, Icons.emergency, Colors.red),
          _buildStatCard('E-FIRs', _dashboardStats['pendingEFIRs'] ?? 0, Icons.description, Colors.orange),
          _buildStatCard('Restricted', _dashboardStats['restrictedAreas'] ?? 0, Icons.warning, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Live Map Tab
  Widget _buildLiveMapTab() {
    return Column(
      children: [
        // Map controls
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by Tourist ID or Name',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) => _performSearch(value),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _initializeDashboard,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
        // Live Map
        Expanded(
          child: _locationError != null 
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.location_off,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _locationError!,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _initializePoliceLocation,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            : FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _mapCenter,
                  initialZoom: 12.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: Theme.of(context).brightness == Brightness.dark
                        ? 'https://tiles.stadiamaps.com/tiles/alidade_smooth_dark/{z}/{x}/{y}{r}.png'
                        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.smart_tourist.app',
                  ),
                  MarkerLayer(markers: _mapMarkers),
                ],
              ),
        ),
      ],
    );
  }

  // SOS Alerts Tab
  Widget _buildSOSAlertsTab() {
    final activeAlerts = _sosAlerts.where((alert) => alert['status'] == 'active').toList();
    
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            border: Border(bottom: BorderSide(color: Colors.red.shade200)),
          ),
          child: Row(
            children: [
              Icon(Icons.emergency, color: Colors.red.shade700, size: 28),
              const SizedBox(width: 12),
              Text(
                'Active SOS Alerts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${activeAlerts.length}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        // Alerts list
        Expanded(
          child: activeAlerts.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: Colors.green),
                      SizedBox(height: 16),
                      Text('No active SOS alerts', style: TextStyle(fontSize: 18)),
                      Text('All tourists are safe', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: activeAlerts.length,
                  itemBuilder: (context, index) => _buildSOSAlertCard(activeAlerts[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildSOSAlertCard(Map<String, dynamic> alert) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade300, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.emergency, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert['touristName'] ?? 'Unknown Tourist',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'ID: ${alert['touristId']}',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  _buildPriorityBadge(alert['priority']),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                alert['description'] ?? 'No description',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      alert['location']['address'] ?? 'Location unknown',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _respondToSOS(alert),
                      icon: const Icon(Icons.directions_run),
                      label: const Text('Respond'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showSOSDetails(alert),
                      icon: const Icon(Icons.info),
                      label: const Text('Details'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tourists Tab
  Widget _buildTouristsTab() {
    return Column(
      children: [
        // Header with search
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            border: Border(bottom: BorderSide(color: Colors.green.shade200)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.group, color: Colors.green.shade700, size: 28),
                  const SizedBox(width: 12),
                  Text(
                    'Registered Tourists',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_tourists.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search by ID, Name, or Nationality',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => _performSearch(value),
              ),
            ],
          ),
        ),
        // Tourists list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _tourists.length,
            itemBuilder: (context, index) => _buildTouristCard(_tourists[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildTouristCard(Map<String, dynamic> tourist) {
    final status = tourist['status'];
    final statusColor = status == 'verified' ? Colors.green : Colors.orange;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: statusColor.withOpacity(0.2),
                  child: Icon(Icons.person, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tourist['name'] ?? 'Unknown',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'ID: ${tourist['id']} • ${tourist['nationality']}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    tourist['location']['address'] ?? 'Location unknown',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showTouristDetails(tourist),
                    icon: const Icon(Icons.info),
                    label: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _trackTourist(tourist),
                    icon: const Icon(Icons.my_location),
                    label: const Text('Track'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // E-FIRs Tab
  Widget _buildEFIRsTab() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            border: Border(bottom: BorderSide(color: Colors.orange.shade200)),
          ),
          child: Row(
            children: [
              Icon(Icons.description, color: Colors.orange.shade700, size: 28),
              const SizedBox(width: 12),
              Text(
                'Electronic FIR Reports',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_efirs.length}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        // E-FIRs list
        Expanded(
          child: _efirs.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No E-FIR reports', style: TextStyle(fontSize: 18)),
                      Text('All incidents resolved', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _efirs.length,
                  itemBuilder: (context, index) => _buildEFIRCard(_efirs[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildEFIRCard(Map<String, dynamic> efir) {
    final status = efir['status'];
    Color statusColor = status == 'under_investigation' ? Colors.orange : 
                        status == 'resolved' ? Colors.green : Colors.red;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.description, color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIR ${efir['id']}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${efir['touristName']} (${efir['touristId']})',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Type: ${efir['incidentType']?.toUpperCase() ?? 'UNKNOWN'}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              efir['description'] ?? 'No description',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.badge, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  'Officer: ${efir['assignedOfficer'] ?? 'Unassigned'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showEFIRDetails(efir),
                    icon: const Icon(Icons.info),
                    label: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateEFIRStatus(efir),
                    icon: const Icon(Icons.edit),
                    label: const Text('Update'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Restricted Areas Tab
  Widget _buildRestrictedAreasTab() {
    final activeAreas = _restrictedAreas.where((area) => area['status'] == 'active').toList();
    
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.purple.shade50,
            border: Border(bottom: BorderSide(color: Colors.purple.shade200)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning, color: Colors.purple.shade700, size: 28),
              const SizedBox(width: 12),
              Text(
                'Restricted Areas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.purple,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${activeAreas.length}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        // Restricted areas list
        Expanded(
          child: activeAreas.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: Colors.green),
                      SizedBox(height: 16),
                      Text('No restricted areas', style: TextStyle(fontSize: 18)),
                      Text('All areas are safe', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: activeAreas.length,
                  itemBuilder: (context, index) => _buildRestrictedAreaCard(activeAreas[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildRestrictedAreaCard(Map<String, dynamic> area) {
    final alertLevel = area['alertLevel'];
    Color alertColor = alertLevel == 'high' ? Colors.red : 
                       alertLevel == 'medium' ? Colors.orange : Colors.yellow;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: alertColor.withOpacity(0.5), width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: alertColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.warning, color: alertColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          area['name'] ?? 'Unknown Area',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Alert Level: ${alertLevel?.toUpperCase()}',
                          style: TextStyle(color: alertColor, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  _buildAlertLevelBadge(alertLevel),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                area['reason'] ?? 'No reason specified',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                'Tourists in area: ${area['touristsInArea'] ?? 0}',
                style: TextStyle(
                  fontSize: 12, 
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRestrictedAreaDetails(area),
                      icon: const Icon(Icons.info),
                      label: const Text('View Details'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showAreaOnMap(area),
                      icon: const Icon(Icons.map),
                      label: const Text('Show on Map'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper methods for UI components
  Widget _buildPriorityBadge(String? priority) {
    Color color = priority == 'high' ? Colors.red :
                  priority == 'medium' ? Colors.orange : Colors.blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priority?.toUpperCase() ?? 'LOW',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String? status) {
    Color color = status == 'verified' || status == 'resolved' ? Colors.green :
                  status == 'under_investigation' ? Colors.orange : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status?.toUpperCase().replaceAll('_', ' ') ?? 'UNKNOWN',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAlertLevelBadge(String? level) {
    Color color = level == 'high' ? Colors.red :
                  level == 'medium' ? Colors.orange : Colors.yellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        level?.toUpperCase() ?? 'LOW',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Action methods
  void _performSearch(String query) {
    // Implement search functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Searching for: $query')),
    );
  }

  void _respondToSOS(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🚨 Respond to SOS'),
        content: Text('Respond to emergency alert from ${alert['touristName']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _mockDataService.updateSOSAlertStatus(alert['id'], 'responding', officerId: 'Officer123');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Emergency response dispatched!')),
              );
            },
            child: const Text('Respond'),
          ),
        ],
      ),
    );
  }

  void _showSOSDetails(Map<String, dynamic> alert) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => _buildSOSDetailsSheet(alert, scrollController),
      ),
    );
  }

  Widget _buildSOSDetailsSheet(Map<String, dynamic> alert, ScrollController scrollController) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.emergency, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SOS Alert Details',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Alert ID: ${alert['id']}',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              controller: scrollController,
              children: [
                _buildDetailItem('Tourist Name', alert['touristName']),
                _buildDetailItem('Tourist ID', alert['touristId']),
                _buildDetailItem('Emergency Type', alert['type']),
                _buildDetailItem('Priority', alert['priority']),
                _buildDetailItem('Status', alert['status']),
                _buildDetailItem('Description', alert['description']),
                _buildDetailItem('Location', alert['location']['address']),
                _buildDetailItem('Timestamp', alert['timestamp']),
                _buildDetailItem('Response Time', alert['estimatedResponseTime']),
                if (alert['respondingOfficer'] != null)
                  _buildDetailItem('Responding Officer', alert['respondingOfficer']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTouristDetails(Map<String, dynamic> tourist) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => _buildTouristDetailsSheet(tourist, scrollController),
      ),
    );
  }

  Widget _buildTouristDetailsSheet(Map<String, dynamic> tourist, ScrollController scrollController) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.green.withOpacity(0.2),
                child: const Icon(Icons.person, color: Colors.green, size: 40),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tourist Details',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      tourist['name'] ?? 'Unknown',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              controller: scrollController,
              children: [
                _buildDetailItem('Tourist ID', tourist['id']),
                _buildDetailItem('Name', tourist['name']),
                _buildDetailItem('Age', tourist['age']?.toString()),
                _buildDetailItem('Nationality', tourist['nationality']),
                _buildDetailItem('Phone', tourist['phone']),
                _buildDetailItem('Email', tourist['email']),
                _buildDetailItem('Check-in Date', tourist['checkInDate']),
                _buildDetailItem('Status', tourist['status']),
                _buildDetailItem('Current Location', tourist['location']['address']),
                _buildDetailItem('Last Location Update', tourist['location']['lastUpdated']),
                const SizedBox(height: 16),
                const Text(
                  'Emergency Contact',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildDetailItem('Contact Name', tourist['emergencyContact']['name']),
                _buildDetailItem('Contact Phone', tourist['emergencyContact']['phone']),
                _buildDetailItem('Relationship', tourist['emergencyContact']['relationship']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _trackTourist(Map<String, dynamic> tourist) {
    final location = tourist['location'];
    final lat = location['latitude'];
    final lng = location['longitude'];
    
    _mapController.move(LatLng(lat, lng), 16.0);
    
    // Switch to Live Map tab
    _tabController.animateTo(0);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tracking ${tourist['name']} on map')),
    );
  }

  void _showEFIRDetails(Map<String, dynamic> efir) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => _buildEFIRDetailsSheet(efir, scrollController),
      ),
    );
  }

  Widget _buildEFIRDetailsSheet(Map<String, dynamic> efir, ScrollController scrollController) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.description, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'E-FIR Details',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'FIR ${efir['id']}',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              controller: scrollController,
              children: [
                _buildDetailItem('FIR ID', efir['id']),
                _buildDetailItem('Tourist Name', efir['touristName']),
                _buildDetailItem('Tourist ID', efir['touristId']),
                _buildDetailItem('Incident Type', efir['incidentType']),
                _buildDetailItem('Status', efir['status']),
                _buildDetailItem('Priority', efir['priority']),
                _buildDetailItem('Description', efir['description']),
                _buildDetailItem('Location', efir['location']['address']),
                _buildDetailItem('Filed Date', efir['filedDate']),
                _buildDetailItem('Assigned Officer', efir['assignedOfficer']),
                _buildDetailItem('Estimated Loss', efir['estimatedLoss']),
                const SizedBox(height: 16),
                const Text(
                  'Evidence',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ...?efir['evidence']?.map<Widget>((evidence) => 
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 4),
                    child: Text('• $evidence'),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Witnesses',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ...?efir['witnesses']?.map<Widget>((witness) => 
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 4),
                    child: Text('• $witness'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _updateEFIRStatus(Map<String, dynamic> efir) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update FIR ${efir['id']}'),
        content: const Text('Update the status of this E-FIR report?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _mockDataService.updateEFIRStatus(efir['id'], 'resolved');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('E-FIR status updated!')),
              );
            },
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );
  }

  void _showRestrictedAreaDetails(Map<String, dynamic> area) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red.shade700),
            const SizedBox(width: 8),
            Text(area['name'] ?? 'Restricted Area'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailItem('Alert Level', area['alertLevel']),
            _buildDetailItem('Status', area['status']),
            _buildDetailItem('Reason', area['reason']),
            _buildDetailItem('Tourists in Area', area['touristsInArea']?.toString()),
            _buildDetailItem('Active From', area['activeFrom']),
            _buildDetailItem('Active To', area['activeTo']),
            const SizedBox(height: 16),
            const Text(
              'Restrictions:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...?area['restrictions']?.map<Widget>((restriction) => 
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 4),
                child: Text('• $restriction'),
              ),
            ),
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
              _showAreaOnMap(area);
            },
            child: const Text('Show on Map'),
          ),
        ],
      ),
    );
  }

  void _showAreaOnMap(Map<String, dynamic> area) {
    final coords = area['coordinates']['center'];
    final lat = coords['latitude'];
    final lng = coords['longitude'];
    
    _mapController.move(LatLng(lat, lng), 15.0);
    
    // Switch to Live Map tab
    _tabController.animateTo(0);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Showing ${area['name']} on map')),
    );
  }

  Widget _buildDetailItem(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value ?? 'N/A'),
          ),
        ],
      ),
    );
  }
}