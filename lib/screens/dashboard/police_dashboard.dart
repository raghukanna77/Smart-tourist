import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/mongodb_service.dart';
import '../../services/mock_mongodb_service.dart';
import '../efir/efir_form_screen.dart';
import '../police/police_station_dashboard.dart';
import '../demo/police_routing_demo_screen.dart';
import '../../widgets/enhanced_button.dart';

class PoliceDashboard extends StatefulWidget {
  const PoliceDashboard({Key? key}) : super(key: key);

  @override
  State<PoliceDashboard> createState() => _PoliceDashboardState();
}

class _PoliceDashboardState extends State<PoliceDashboard> with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _fabAnimationController;
  late Animation<double> _fabAnimation;
  
  // Firebase streams for real-time data
  Stream<QuerySnapshot>? _sosAlertsStream;
  Stream<QuerySnapshot>? _efirsStream;
  Stream<QuerySnapshot>? _restrictedAlertsStream;
  Stream<QuerySnapshot>? _touristsStream;
  
  // Data variables
  List<Map<String, dynamic>> _allTourists = [];
  List<Map<String, dynamic>> _activeAlerts = [];
  List<Map<String, dynamic>> _restrictedAreas = [];
  List<Map<String, dynamic>> _efirReports = [];
  List<Map<String, dynamic>> _deviceLocations = [];
  
  // Chart data for analytics
  Map<String, int> _incidentTypeDistribution = {};
  Map<String, int> _statusDistribution = {};
  
  // UI state
  String? _error;
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  
  // Missing variables from old dashboard
  final TextEditingController _idController = TextEditingController();
  LatLng? _touristLocation;
  Map<String, dynamic>? _touristInfo;
  bool _isFetchingTourist = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = CurvedAnimation(
      parent: _fabAnimationController,
      curve: Curves.easeInOut,
    );
    _initializeFirebaseStreams();
    _initializeDashboard();
    _fabAnimationController.forward();
  }

  void _initializeFirebaseStreams() {
    try {
      final firestore = FirebaseFirestore.instance;

      _sosAlertsStream = firestore
          .collection('sos_alerts')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .snapshots();

      _efirsStream = firestore
          .collection('efirs')
          .orderBy('filedDate', descending: true)
          .limit(50)
          .snapshots();

      _restrictedAlertsStream = firestore
          .collection('restricted_alerts')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .snapshots();

      _touristsStream = firestore
          .collection('tourists')
          .where('status', isEqualTo: 'active')
          .snapshots();

      print('✅ Firebase streams initialized successfully');
    } catch (e) {
      print('❌ Error initializing Firebase streams: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _idController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  Future<void> _initializeDashboard() async {
    setState(() => _isLoading = true);
    
    try {
      print('🔄 Initializing Police Dashboard...');
      
      if (kIsWeb) {
        // Use mock service for web
        print('🌐 Running on Web - Using Mock Data');
        await MockMongoDBService.connect();
      } else {
        // Use real MongoDB for mobile/desktop
        print('� Running on Mobile/Desktop - Connecting to MongoDB');
        if (!MongoDBService.isConnected) {
          await MongoDBService.connect();
        }
      }
      
      print('✅ Database connected successfully');
      await _loadAllData();
      
      setState(() {
        _isLoading = false;
        _error = null;
      });
      
      print('🎉 Police Dashboard loaded successfully');
    } catch (e) {
      print('❌ Dashboard initialization failed: $e');
      setState(() {
        _error = 'Dashboard initialization failed: $e\n\n${kIsWeb ? "Web Demo Mode" : "Please ensure MongoDB is running on localhost:27017"}';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAllData() async {
    try {
      print('🔄 Loading dashboard data...');
      
      if (kIsWeb) {
        // Load mock data for web
        final tourists = await MockMongoDBService.getMockTourists();
        final alerts = await MockMongoDBService.getMockSOSAlerts();
        final areas = await MockMongoDBService.getMockRestrictedAreas();
        final efirs = await MockMongoDBService.getMockEFIRReports();
        final locations = await MockMongoDBService.getMockDeviceLocations();
        
        setState(() {
          _allTourists = tourists;
          _activeAlerts = alerts;
          _restrictedAreas = areas;
          _efirReports = efirs;
          _deviceLocations = locations;
        });
        
        print('✅ Mock data loaded successfully');
      } else {
        // Load real data for mobile/desktop
        final tourists = await MongoDBService.users.find({'userType': 'tourist'}).toList();
        final alerts = await MongoDBService.getActiveSOSAlerts();
        final areas = await MongoDBService.getRestrictedAreas();
        final efirs = await MongoDBService.getEFIRReports();
        final locations = await MongoDBService.deviceLocations.find().toList();
        
        setState(() {
          _allTourists = tourists;
          _activeAlerts = alerts;
          _restrictedAreas = areas;
          _efirReports = efirs;
          _deviceLocations = locations;
        });
        
        print('✅ Real data loaded successfully');
      }
      
      print('📊 Data summary:');
      print('  - Tourists: ${_allTourists.length}');
      print('  - SOS Alerts: ${_activeAlerts.length}');
      print('  - Restricted Areas: ${_restrictedAreas.length}');
      print('  - E-FIRs: ${_efirReports.length}');
      print('  - Device Locations: ${_deviceLocations.length}');
      
    } catch (e) {
      print('❌ Error loading dashboard data: $e');
      throw Exception('Failed to load dashboard data: $e');
    }
  }

  Future<void> _fetchTouristLocation() async {
    setState(() {
      _error = null;
      _touristLocation = null;
      _isFetchingTourist = true;
      _touristInfo = null;
    });
    
    final id = _idController.text.trim();
    if (id.isEmpty) {
      setState(() {
        _error = 'Please enter a Digital ID';
        _isFetchingTourist = false;
      });
      return;
    }

    try {
      // Get tourist info
      final touristData = await MongoDBService.getUserByDigitalId(id);
      if (touristData == null) {
        setState(() {
          _error = 'Tourist not found';
          _isFetchingTourist = false;
        });
        return;
      }

      // Get tourist location
      final locationData = await MongoDBService.getDeviceLocationByDigitalId(id);
      if (locationData == null) {
        setState(() {
          _error = 'Location not available for this tourist';
          _isFetchingTourist = false;
        });
        return;
      }

      final latitude = (locationData['latitude'] as num?)?.toDouble() ?? 0.0;
      final longitude = (locationData['longitude'] as num?)?.toDouble() ?? 0.0;

      setState(() {
        _touristLocation = LatLng(latitude, longitude);
        _touristInfo = touristData;
        _isFetchingTourist = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error fetching location: $e';
        _isFetchingTourist = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 768;
    final isTablet = size.width >= 768 && size.width < 1024;
    
    if (_isLoading) {
      return Scaffold(
        appBar: _buildAppBar(context, 'Police Dashboard'),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Loading Police Dashboard...',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: _buildAppBar(context, 'Police Dashboard'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 24),
                Text(
                  _error!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                EnhancedButton(
                  text: 'Retry',
                  icon: Icons.refresh,
                  onPressed: _initializeDashboard,
                  type: ButtonType.elevated,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: _buildAppBar(context, 'Police Control Center'),
      body: isMobile ? _buildMobileLayout(context) : _buildDesktopLayout(context),
      floatingActionButton: ScaleTransition(
        scale: _fabAnimation,
        child: FloatingActionButton.extended(
          onPressed: () => _showQuickActionsDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Quick Actions'),
          backgroundColor: colorScheme.primary,
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, String title) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return AppBar(
      title: Text(title),
      backgroundColor: colorScheme.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Back',
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _initializeDashboard,
          tooltip: 'Refresh',
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          tooltip: 'More options',
          onSelected: (value) {
            switch (value) {
              case 'station_dashboard':
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PoliceStationDashboard(
                      stationId: 'PS001',
                      stationName: 'Central Police Station',
                      officerName: 'Inspector Rajesh Kumar',
                    ),
                  ),
                );
                break;
                    ),
                  );
                  break;
                case 'routing_demo':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PoliceRoutingDemoScreen(),
                    ),
                  );
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'station_dashboard',
                child: Row(
                  children: [
                    Icon(Icons.local_police),
                    SizedBox(width: 8),
                    Text('Station Dashboard'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'routing_demo',
                child: Row(
                  children: [
                    Icon(Icons.route),
                    SizedBox(width: 8),
                    Text('Routing Demo'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadAllData,
          ),
          IconButton(
            icon: Icon(Icons.notifications, 
              color: _activeAlerts.isNotEmpty ? Colors.red : Colors.white),
            onPressed: () => _tabController.animateTo(1),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.map), text: 'Live Map'),
            Tab(icon: Icon(Icons.warning), text: 'SOS Alerts'),
            Tab(icon: Icon(Icons.people), text: 'Tourists'),
            Tab(icon: Icon(Icons.report), text: 'E-FIRs'),
            Tab(icon: Icon(Icons.location_off), text: 'Restricted'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Statistics Overview Section
          _buildStatisticsOverview(),
          // Tab Content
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

  // Live Map Tab
  Widget _buildLiveMapTab() {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 768;
    
    return Column(
      children: [
        // Analytics Overview Section
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Analytics Overview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 16),
              isMobile
                  ? Column(
                      children: [
                        _buildIncidentTypeChart(),
                        SizedBox(height: 16),
                        _buildStatusDistributionChart(),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: _buildIncidentTypeChart()),
                        SizedBox(width: 16),
                        Expanded(child: _buildStatusDistributionChart()),
                      ],
                    ),
            ],
          ),
        ),
        
        // Search and Stats Bar
        Container(
          padding: EdgeInsets.all(16),
          color: Colors.grey.shade100,
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Search Tourist by Digital ID',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: () => _searchController.clear(),
                  ),
                ),
                onSubmitted: (value) => _searchTourist(value),
              ),
              SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildStatCard('Active Tourists', _allTourists.length.toString(), Colors.blue),
                    SizedBox(width: 12),
                    _buildStatCard('SOS Alerts', _activeAlerts.length.toString(), Colors.red),
                    SizedBox(width: 12),
                    _buildStatCard('Restricted Areas', _restrictedAreas.length.toString(), Colors.orange),
                    SizedBox(width: 12),
                    _buildStatCard('E-FIRs', _efirReports.length.toString(), Colors.green),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Map
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              center: LatLng(40.7128, -74.0060), // NYC center
              zoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                subdomains: ['a', 'b', 'c'],
              ),
              // Restricted areas
              if (_restrictedAreas.isNotEmpty)
                PolygonLayer(
                  polygons: _restrictedAreas.map((area) {
                    final coords = area['coordinates'] as List;
                    final points = coords
                        .where((coord) => coord != null && coord['lat'] != null && coord['lng'] != null)
                        .map((coord) => 
                          LatLng(
                            (coord['lat'] as num).toDouble(), 
                            (coord['lng'] as num).toDouble()
                          )
                        ).toList();
                    
                    return Polygon(
                      points: points,
                      color: Colors.red.withOpacity(0.3),
                      borderColor: Colors.red,
                      borderStrokeWidth: 2,
                      label: area['name'],
                    );
                  }).toList(),
                ),
              // Tourist locations
              MarkerLayer(
                markers: _deviceLocations
                    .where((location) => location['latitude'] != null && location['longitude'] != null)
                    .map<Marker>((location) {
                  return Marker(
                    width: 80.0,
                    height: 80.0,
                    point: LatLng(
                      (location['latitude'] as num).toDouble(), 
                      (location['longitude'] as num).toDouble()
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.person_pin_circle, color: Colors.blue, size: 40),
                        Container(
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [BoxShadow(blurRadius: 2, color: Colors.black26)],
                          ),
                          child: Text(
                            location['deviceId'] ?? 'Tourist',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              // SOS Alert markers
              MarkerLayer(
                markers: _activeAlerts
                    .where((alert) {
                      final location = alert['location'] as Map<String, dynamic>?;
                      return location != null && location['latitude'] != null && location['longitude'] != null;
                    })
                    .map<Marker>((alert) {
                      final location = alert['location'] as Map<String, dynamic>;
                  return Marker(
                    width: 60.0,
                    height: 60.0,
                    point: LatLng(
                      (location['latitude'] as num).toDouble(), 
                      (location['longitude'] as num).toDouble()
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(blurRadius: 4, color: Colors.black26)],
                      ),
                      child: Icon(Icons.warning, color: Colors.white, size: 30),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Statistics Overview Section
  Widget _buildStatisticsOverview() {
    // Calculate statistics
    final sosAlertsCount = _activeAlerts.length;
    final highPriorityAlerts = _activeAlerts.where((alert) => 
      (alert['priority'] as String?)?.toLowerCase() == 'high' || 
      (alert['priority'] as String?)?.toLowerCase() == 'urgent'
    ).length;
    
    final efirCount = _efirReports.length;
    final pendingEfirs = _efirReports.where((efir) => 
      (efir['status'] as String?)?.toLowerCase() == 'pending' ||
      (efir['status'] as String?)?.toLowerCase() == 'under investigation'
    ).length;
    
    final restrictedAreasCount = _restrictedAreas.length;
    final activeRestrictions = _restrictedAreas.where((area) {
      final now = DateTime.now();
      final activeFrom = DateTime.tryParse(area['activeFrom'] ?? '');
      final activeTo = DateTime.tryParse(area['activeTo'] ?? '');
      return activeFrom != null && activeTo != null && 
             now.isAfter(activeFrom) && now.isBefore(activeTo);
    }).length;
    
    final touristsCount = _allTourists.length;
    final activeTourists = _allTourists.where((tourist) => 
      (tourist['status'] as String?)?.toLowerCase() == 'active'
    ).length;

    // Update chart data
    _updateChartData();

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.1),
            Theme.of(context).colorScheme.secondary.withOpacity(0.1),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Real-time Police Dashboard',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: _sosAlertsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final criticalAlerts = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return (data['priority'] as String?)?.toLowerCase() == 'critical' ||
                             (data['priority'] as String?)?.toLowerCase() == 'urgent';
                    }).length;
                    
                    if (criticalAlerts > 0) {
                      return Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.emergency, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              '$criticalAlerts CRITICAL',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                  }
                  return Container();
                },
              ),
            ],
          ),
          SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildEnhancedStatCard(
                  'SOS Alerts',
                  sosAlertsCount.toString(),
                  Colors.red,
                  subtitle: '$highPriorityAlerts high priority',
                  icon: Icons.warning,
                  stream: _sosAlertsStream,
                ),
                SizedBox(width: 12),
                _buildEnhancedStatCard(
                  'Filed FIRs',
                  efirCount.toString(),
                  Colors.orange,
                  subtitle: '$pendingEfirs pending',
                  icon: Icons.report_problem,
                  stream: _efirsStream,
                ),
                SizedBox(width: 12),
                _buildEnhancedStatCard(
                  'Restricted Areas',
                  restrictedAreasCount.toString(),
                  Colors.purple,
                  subtitle: '$activeRestrictions active',
                  icon: Icons.location_off,
                ),
                SizedBox(width: 12),
                _buildEnhancedStatCard(
                  'Active Tourists',
                  touristsCount.toString(),
                  Colors.blue,
                  subtitle: '$activeTourists online',
                  icon: Icons.people,
                  stream: _touristsStream,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _updateChartData() {
    // Update incident type distribution
    _incidentTypeDistribution.clear();
    for (var alert in _activeAlerts) {
      final type = alert['emergencyType'] ?? 'Unknown';
      _incidentTypeDistribution[type] = (_incidentTypeDistribution[type] ?? 0) + 1;
    }

    for (var efir in _efirReports) {
      final type = efir['incidentType'] ?? 'Unknown';
      _incidentTypeDistribution[type] = (_incidentTypeDistribution[type] ?? 0) + 1;
    }

    // Update status distribution
    _statusDistribution.clear();
    for (var efir in _efirReports) {
      final status = efir['status'] ?? 'Pending';
      _statusDistribution[status] = (_statusDistribution[status] ?? 0) + 1;
    }
  }

  Widget _buildEnhancedStatCard(
    String title,
    String value,
    Color color, {
    String? subtitle,
    IconData? icon,
    Stream<QuerySnapshot>? stream,
  }) {
    return Container(
      width: 180,
      child: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          final isLoading = snapshot.connectionState == ConnectionState.waiting;
          final hasError = snapshot.hasError;
          final realTimeValue = snapshot.hasData ? snapshot.data!.docs.length.toString() : value;

          return TweenAnimationBuilder<double>(
            duration: Duration(milliseconds: 800),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, animation, child) {
              return Transform.scale(
                scale: 0.9 + (0.1 * animation),
                child: Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.2),
                        blurRadius: 12,
                        offset: Offset(0, 6),
                      ),
                    ],
                    border: Border.all(color: color.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon, color: color, size: 24),
                          ),
                          Spacer(),
                          if (isLoading)
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            )
                          else if (hasError)
                            Icon(Icons.error, color: Colors.red, size: 20)
                          else
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'LIVE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        stream != null ? realTimeValue : value,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: color.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // SOS Alerts Tab
  Widget _buildSOSAlertsTab() {
    // Categorize alerts by priority and type
    final highPriorityAlerts = _activeAlerts.where((alert) => 
      (alert['priority'] as String?)?.toLowerCase() == 'high' || 
      (alert['priority'] as String?)?.toLowerCase() == 'urgent'
    ).toList();
    
    final mediumPriorityAlerts = _activeAlerts.where((alert) => 
      (alert['priority'] as String?)?.toLowerCase() == 'medium'
    ).toList();
    
    final lowPriorityAlerts = _activeAlerts.where((alert) => 
      (alert['priority'] as String?)?.toLowerCase() == 'low'
    ).toList();

    // Categorize by alert types
    final alertTypeStats = <String, int>{};
    for (var alert in _activeAlerts) {
      final type = alert['emergencyType'] ?? alert['alertType'] ?? 'Unknown';
      alertTypeStats[type] = (alertTypeStats[type] ?? 0) + 1;
    }

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Header with statistics
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SOS Emergency Alerts',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Total: ${_activeAlerts.length} active alerts',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PoliceRoutingDemoScreen(),
                  ),
                );
              },
              icon: Icon(Icons.route),
              label: Text('View Routing'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade600,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),

        // Alert Type Statistics
        if (_activeAlerts.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alert Categories',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: alertTypeStats.entries.map((entry) => 
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    ).toList(),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
        ],

        // Priority-based alert sections
        if (_activeAlerts.isEmpty)
          Center(
            child: Column(
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green),
                SizedBox(height: 16),
                Text('No active SOS alerts', style: TextStyle(fontSize: 18)),
                Text('All tourists are safe', style: TextStyle(color: Colors.grey)),
                SizedBox(height: 16),
                Text('Police Station Routing System Active', 
                     style: TextStyle(color: Colors.blue.shade600, fontWeight: FontWeight.w500)),
                Text('SOS alerts are automatically routed to nearest stations', 
                     style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          )
        else ...[
          // High Priority Alerts
          if (highPriorityAlerts.isNotEmpty) ...[
            _buildAlertSection('High Priority Alerts', highPriorityAlerts, Colors.red),
            SizedBox(height: 16),
          ],
          
          // Medium Priority Alerts  
          if (mediumPriorityAlerts.isNotEmpty) ...[
            _buildAlertSection('Medium Priority Alerts', mediumPriorityAlerts, Colors.orange),
            SizedBox(height: 16),
          ],
          
          // Low Priority Alerts
          if (lowPriorityAlerts.isNotEmpty) ...[
            _buildAlertSection('Low Priority Alerts', lowPriorityAlerts, Colors.yellow.shade700),
          ],
        ],
      ],
    );
  }

  Widget _buildAlertSection(String title, List<Map<String, dynamic>> alerts, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.priority_high, color: color, size: 20),
              SizedBox(width: 8),
              Text(
                '$title (${alerts.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8),
        ...alerts.map((alert) => Card(
          margin: EdgeInsets.only(bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: color, width: 4)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning, color: color),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          alert['emergencyType'] ?? alert['alertType'] ?? 'Emergency',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color,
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
                      Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('Tourist: ${alert['touristName'] ?? alert['userId'] ?? 'Unknown'}'),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('Time: ${alert['timestamp'] ?? 'Unknown'}'),
                    ],
                  ),
                  if (alert['location'] != null) ...[
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Location: ${alert['location']['address'] ?? '${alert['location']['latitude']}, ${alert['location']['longitude']}'}',
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (alert['description'] != null) ...[
                    SizedBox(height: 8),
                    Text(
                      'Description: ${alert['description']}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          // Handle view details
                          _showAlertDetails(alert);
                        },
                        icon: Icon(Icons.info_outline, size: 16),
                        label: Text('View Details'),
                        style: TextButton.styleFrom(foregroundColor: color),
                      ),
                      SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Handle respond to alert
                          _respondToAlert(alert);
                        },
                        icon: Icon(Icons.emergency, size: 16),
                        label: Text('Respond'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: color,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        )).toList(),
      ],
    );
  }
                          child: Text(
                            alert['emergencyType'] ?? alert['alertType'] ?? 'Emergency',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red,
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
                    
                    // Tourist Information
                    Text('Tourist: ${alert['touristName'] ?? alert['userId'] ?? 'Unknown'}', 
                         style: TextStyle(fontWeight: FontWeight.w500)),
                    Text('Tourist ID: ${alert['touristId'] ?? alert['userId'] ?? 'Unknown'}'),
                    
                    // Location Information
                    if (alert['location'] != null) ...[
                      Text('Location: ${alert['location']['latitude']?.toStringAsFixed(4)}, ${alert['location']['longitude']?.toStringAsFixed(4)}'),
                    ] else ...[
                      Text('Location: ${alert['latitude']}, ${alert['longitude']}'),
                    ],
                    
                    Text('Time: ${alert['timestamp']?.toString() ?? 'Unknown'}'),
                    
                    // Police Station Routing Information
                    if (alert['routedToStation'] != null) ...[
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
                            Row(
                              children: [
                                Icon(Icons.local_police, color: Colors.blue, size: 20),
                                SizedBox(width: 8),
                                Text('Routed to Police Station', 
                                     style: TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(height: 4),
                            Text('Station: ${alert['routedToStation']['stationName']}'),
                            Text('Officer: ${alert['routedToStation']['officerInCharge']}'),
                            Text('Distance: ${alert['routedToStation']['distanceKm']?.toStringAsFixed(1)} km'),
                            Text('ETA: ${alert['routedToStation']['estimatedResponseTime']} minutes'),
                            if (alert['responseTeam'] != null)
                              Text('Response Team: ${alert['responseTeam']}'),
                            if (alert['estimatedArrival'] != null)
                              Text('Team ETA: ${alert['estimatedArrival']}'),
                          ],
                        ),
                      ),
                    ],
                    
                    // Additional Information
                    if (alert['additionalInfo'] != null) ...[
                      SizedBox(height: 8),
                      Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Additional Info:', 
                                 style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(alert['additionalInfo']),
                          ],
                        ),
                      ),
                    ],
                    
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _respondToAlert(alert),
                            icon: Icon(Icons.location_on),
                            label: Text('View Location'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _resolveAlert(alert),
                            icon: Icon(Icons.check),
                            label: Text('Mark Resolved'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )).toList(),
      ],
    );
  }

  // Tourists Tab
  Widget _buildTouristsTab() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Text(
          'Registered Tourists (${_allTourists.length})',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 16),
        ..._allTourists.map((tourist) => Card(
          margin: EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: tourist['isVerified'] ? Colors.green : Colors.orange,
              child: Icon(
                tourist['isVerified'] ? Icons.verified_user : Icons.person,
                color: Colors.white,
              ),
            ),
            title: Text(tourist['name'] ?? 'Unknown'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ID: ${tourist['digitalId']}'),
                Text('Phone: ${tourist['phone'] ?? 'N/A'}'),
                Text('Nationality: ${tourist['nationality'] ?? 'N/A'}'),
              ],
            ),
            trailing: Column(
              children: [
                Icon(
                  tourist['isVerified'] ? Icons.check_circle : Icons.warning,
                  color: tourist['isVerified'] ? Colors.green : Colors.orange,
                ),
                Text(
                  tourist['isVerified'] ? 'Verified' : 'Pending',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
            onTap: () => _showTouristDetails(tourist),
          ),
        )).toList(),
      ],
    );
  }

  // E-FIRs Tab
  Widget _buildEFIRsTab() {
    // Categorize FIRs by status
    final pendingFirs = _efirReports.where((fir) => 
      (fir['status'] as String?)?.toLowerCase() == 'pending' ||
      (fir['status'] as String?)?.toLowerCase() == 'filed'
    ).toList();
    
    final investigationFirs = _efirReports.where((fir) => 
      (fir['status'] as String?)?.toLowerCase() == 'under investigation' ||
      (fir['status'] as String?)?.toLowerCase() == 'investigating'
    ).toList();
    
    final resolvedFirs = _efirReports.where((fir) => 
      (fir['status'] as String?)?.toLowerCase() == 'resolved' ||
      (fir['status'] as String?)?.toLowerCase() == 'closed'
    ).toList();

    // Categorize by incident types
    final incidentTypeStats = <String, int>{};
    for (var fir in _efirReports) {
      final type = fir['incidentType'] ?? 'Unknown';
      incidentTypeStats[type] = (incidentTypeStats[type] ?? 0) + 1;
    }

    return Column(
      children: [
        // Header with File New E-FIR button
        Container(
          padding: EdgeInsets.all(16),
          color: Colors.blue.shade50,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Electronic FIR Reports',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Total: ${_efirReports.length} reports filed',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EFIRFormScreen(),
                        ),
                      ).then((_) => _loadAllData()); // Refresh data after filing E-FIR
                    },
                    icon: Icon(Icons.add),
                    label: Text('File New E-FIR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              
              // Statistics Overview
              if (_efirReports.isNotEmpty) ...[
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatusStatCard('Pending', pendingFirs.length, Colors.orange),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatusStatCard('Investigating', investigationFirs.length, Colors.blue),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatusStatCard('Resolved', resolvedFirs.length, Colors.green),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        
        // E-FIR List
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(16),
            children: [
              // Incident Type Statistics
              if (_efirReports.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Incident Categories',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: incidentTypeStats.entries.map((entry) => 
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Text(
                                '${entry.key}: ${entry.value}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            )
                          ).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),
              ],

              if (_efirReports.isEmpty)
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.assignment, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No FIR reports filed', style: TextStyle(fontSize: 18)),
                      SizedBox(height: 16),
                      Text('Use the "File New E-FIR" button above to create a report', 
                           style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                )
              else ...[
                // Pending FIRs Section
                if (pendingFirs.isNotEmpty) ...[
                  _buildFirSection('Pending FIRs (Require Action)', pendingFirs, Colors.orange),
                  SizedBox(height: 16),
                ],
                
                // Under Investigation FIRs
                if (investigationFirs.isNotEmpty) ...[
                  _buildFirSection('Under Investigation', investigationFirs, Colors.blue),
                  SizedBox(height: 16),
                ],
                
                // Resolved FIRs
                if (resolvedFirs.isNotEmpty) ...[
                  _buildFirSection('Resolved FIRs', resolvedFirs, Colors.green),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusStatCard(String title, int count, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFirSection(String title, List<Map<String, dynamic>> firs, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.folder_open, color: color, size: 20),
              SizedBox(width: 8),
              Text(
                '$title (${firs.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8),
        ...firs.map((efir) => Card(
          margin: EdgeInsets.only(bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: color, width: 4),
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.report_problem, color: color),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          efir['incidentType'] ?? 'Incident',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          efir['status'] ?? 'Pending',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.confirmation_number, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('FIR No: ${efir['firNumber'] ?? efir['id'] ?? 'N/A'}'),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('Complainant: ${efir['complainantName'] ?? 'Unknown'}'),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('Filed: ${efir['filedDate'] ?? efir['timestamp'] ?? 'Unknown'}'),
                    ],
                  ),
                  if (efir['location'] != null) ...[
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Location: ${efir['location']['address'] ?? efir['incidentLocation'] ?? 'Not specified'}',
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (efir['description'] != null) ...[
                    SizedBox(height: 8),
                    Text(
                      'Description: ${efir['description']}',
                      style: TextStyle(color: Colors.grey.shade700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          _showFirDetails(efir);
                        },
                        icon: Icon(Icons.visibility, size: 16),
                        label: Text('View Details'),
                        style: TextButton.styleFrom(foregroundColor: color),
                      ),
                      SizedBox(width: 8),
                      if ((efir['status'] as String?)?.toLowerCase() == 'pending') ...[
                        ElevatedButton.icon(
                          onPressed: () {
                            _updateFirStatus(efir, 'Under Investigation');
                          },
                          icon: Icon(Icons.search, size: 16),
                          label: Text('Investigate'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ] else if ((efir['status'] as String?)?.toLowerCase() == 'under investigation') ...[
                        ElevatedButton.icon(
                          onPressed: () {
                            _updateFirStatus(efir, 'Resolved');
                          },
                          icon: Icon(Icons.check, size: 16),
                          label: Text('Resolve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        )).toList(),
      ],
    );
  }
                                decoration: BoxDecoration(
                                  color: _getStatusColor(efir['status']),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  efir['status'] ?? 'Filed',
                                  style: TextStyle(color: Colors.white, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Text('FIR ID: ${efir['firId']}', 
                               style: TextStyle(fontWeight: FontWeight.w500)),
                          Text('Reported by: ${efir['reportedBy']}'),
                          Text('Location: ${efir['location']}'),
                          Text('Description: ${efir['description']}'),
                          Text('Officer: ${efir['assignedOfficer'] ?? 'Unassigned'}'),
                          Text('Date: ${efir['timestamp']?.toString() ?? 'Unknown'}'),
                          
                          // Show specific details if available
                          if (efir['specificDetails'] != null && efir['specificDetails'].isNotEmpty) ...[
                            SizedBox(height: 8),
                            ExpansionTile(
                              title: Text('Specific Details', style: TextStyle(fontWeight: FontWeight.w500)),
                              children: [
                                Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: efir['specificDetails'].entries.map<Widget>((entry) {
                                      return Padding(
                                        padding: EdgeInsets.symmetric(vertical: 2),
                                        child: Text('${entry.key}: ${entry.value}'),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )).toList(),
            ],
          ),
        ),
      ],
    );
  }

  // Restricted Areas Tab
  Widget _buildRestrictedAreasTab() {
    // Categorize restricted areas by status
    final activeAreas = _restrictedAreas.where((area) {
      final now = DateTime.now();
      final activeFrom = DateTime.tryParse(area['activeFrom'] ?? '');
      final activeTo = DateTime.tryParse(area['activeTo'] ?? '');
      return activeFrom != null && activeTo != null && 
             now.isAfter(activeFrom) && now.isBefore(activeTo);
    }).toList();
    
    final upcomingAreas = _restrictedAreas.where((area) {
      final now = DateTime.now();
      final activeFrom = DateTime.tryParse(area['activeFrom'] ?? '');
      return activeFrom != null && now.isBefore(activeFrom);
    }).toList();
    
    final expiredAreas = _restrictedAreas.where((area) {
      final now = DateTime.now();
      final activeTo = DateTime.tryParse(area['activeTo'] ?? '');
      return activeTo != null && now.isAfter(activeTo);
    }).toList();

    // Categorize by restriction level
    final highSecurityAreas = _restrictedAreas.where((area) => 
      (area['restrictionLevel'] as String?)?.toLowerCase() == 'high'
    ).toList();
    
    final mediumSecurityAreas = _restrictedAreas.where((area) => 
      (area['restrictionLevel'] as String?)?.toLowerCase() == 'medium'
    ).toList();
    
    final lowSecurityAreas = _restrictedAreas.where((area) => 
      (area['restrictionLevel'] as String?)?.toLowerCase() == 'low'
    ).toList();

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Header with Add New Area button
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Restricted Areas Management',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Total: ${_restrictedAreas.length} areas • Active: ${activeAreas.length}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                _showAddRestrictedAreaDialog();
              },
              icon: Icon(Icons.add),
              label: Text('Add Area'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple.shade600,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),

        // Status Overview Cards
        Row(
          children: [
            Expanded(
              child: _buildStatusStatCard('Active', activeAreas.length, Colors.red),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatusStatCard('Upcoming', upcomingAreas.length, Colors.orange),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatusStatCard('Expired', expiredAreas.length, Colors.grey),
            ),
          ],
        ),
        SizedBox(height: 16),

        // Security Level Statistics
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Security Level Distribution',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSecurityLevelCard('High Security', highSecurityAreas.length, Colors.red),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildSecurityLevelCard('Medium Security', mediumSecurityAreas.length, Colors.orange),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildSecurityLevelCard('Low Security', lowSecurityAreas.length, Colors.yellow.shade700),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 16),

        // Active Restricted Areas (High Priority)
        if (activeAreas.isNotEmpty) ...[
          _buildRestrictedAreasSection('Active Restrictions (Currently In Effect)', activeAreas, Colors.red),
          SizedBox(height: 16),
        ],
        
        // Upcoming Restricted Areas
        if (upcomingAreas.isNotEmpty) ...[
          _buildRestrictedAreasSection('Upcoming Restrictions', upcomingAreas, Colors.orange),
          SizedBox(height: 16),
        ],
        
        // Expired Areas (for reference)
        if (expiredAreas.isNotEmpty) ...[
          _buildRestrictedAreasSection('Expired Restrictions', expiredAreas, Colors.grey),
        ],

        // All areas if no specific categorization
        if (_restrictedAreas.isEmpty)
          Center(
            child: Column(
              children: [
                Icon(Icons.location_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No restricted areas defined', style: TextStyle(fontSize: 18)),
                SizedBox(height: 16),
                Text('Use the "Add Area" button to create restricted zones', 
                     style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSecurityLevelCard(String title, int count, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 10, color: color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRestrictedAreasSection(String title, List<Map<String, dynamic>> areas, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.shield, color: color, size: 20),
              SizedBox(width: 8),
              Text(
                '$title (${areas.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8),
        ...areas.map((area) => Card(
          margin: EdgeInsets.only(bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: _getRestrictionLevelColor(area['restrictionLevel']),
                  width: 4,
                ),
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_off, color: _getRestrictionLevelColor(area['restrictionLevel'])),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          area['name'] ?? 'Restricted Area',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getRestrictionLevelColor(area['restrictionLevel']),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          area['restrictionLevel'] ?? 'Medium',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.badge, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Text('Area ID: ${area['areaId'] ?? 'N/A'}'),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.description, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text('Description: ${area['description'] ?? 'No description provided'}'),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 16, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text('Active: ${area['activeFrom'] ?? 'Unknown'} - ${area['activeTo'] ?? 'Unknown'}'),
                      ),
                    ],
                  ),
                  if (area['reason'] != null) ...[
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.info, size: 16, color: Colors.grey.shade600),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text('Reason: ${area['reason']}'),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          _showAreaOnMap(area);
                        },
                        icon: Icon(Icons.map, size: 16),
                        label: Text('View on Map'),
                        style: TextButton.styleFrom(foregroundColor: Colors.blue),
                      ),
                      SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          _editRestrictedArea(area);
                        },
                        icon: Icon(Icons.edit, size: 16),
                        label: Text('Edit'),
                        style: TextButton.styleFrom(foregroundColor: Colors.orange),
                      ),
                      SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          _deleteRestrictedArea(area);
                        },
                        icon: Icon(Icons.delete, size: 16),
                        label: Text('Delete'),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        )).toList(),
      ],
    );
  }

  // Helper methods
  Widget _buildStatCard(String title, String value, Color color, {String? subtitle, IconData? icon}) {
    return Container(
      width: 160,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: color, size: 20),
                SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          if (subtitle != null) ...[
            SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: color.withOpacity(0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'filed':
        return Colors.blue;
      case 'under investigation':
        return Colors.orange;
      case 'resolved':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Color _getRestrictionLevelColor(String? level) {
    switch (level?.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.yellow;
      default:
        return Colors.grey;
    }
  }

  void _searchTourist(String digitalId) {
    // Implement tourist search logic
    print('Searching for tourist: $digitalId');
  }

  void _respondToAlert(Map<String, dynamic> alert) {
    // Switch to map tab and focus on alert location
    _tabController.animateTo(0);
    print('Responding to alert: ${alert['alertId']}');
  }

  void _resolveAlert(Map<String, dynamic> alert) {
    // Mark alert as resolved
    print('Resolving alert: ${alert['alertId']}');
    // Implement resolve logic here
  }

  void _showTouristDetails(Map<String, dynamic> tourist) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tourist['name'] ?? 'Tourist Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Digital ID: ${tourist['digitalId']}'),
            Text('Email: ${tourist['email']}'),
            Text('Phone: ${tourist['phone']}'),
            Text('Nationality: ${tourist['nationality']}'),
            Text('Passport: ${tourist['passportNumber']}'),
            Text('Verified: ${tourist['isVerified'] ? 'Yes' : 'No'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _searchTourist(tourist['digitalId']);
            },
            child: Text('Track Location'),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            elevation: 2,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabs: const [
                Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
                Tab(icon: Icon(Icons.location_on), text: 'Tracking'),
                Tab(icon: Icon(Icons.warning), text: 'Alerts'),
                Tab(icon: Icon(Icons.description), text: 'Reports'),
                Tab(icon: Icon(Icons.map), text: 'Map'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(context, isMobile: true),
                _buildTrackingTab(context, isMobile: true),
                _buildAlertsTab(context, isMobile: true),
                _buildReportsTab(context, isMobile: true),
                _buildMapTab(context, isMobile: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Row(
      children: [
        NavigationRail(
          selectedIndex: _tabController.index,
          onDestinationSelected: (index) {
            setState(() {
              _tabController.animateTo(index);
            });
          },
          destinations: const [
            NavigationRailDestination(
              icon: Icon(Icons.dashboard),
              label: Text('Overview'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.location_on),
              label: Text('Tracking'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.warning),
              label: Text('Alerts'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.description),
              label: Text('Reports'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.map),
              label: Text('Map'),
            ),
          ],
        ),
        const VerticalDivider(thickness: 1, width: 1),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(context, isMobile: false),
              _buildTrackingTab(context, isMobile: false),
              _buildAlertsTab(context, isMobile: false),
              _buildReportsTab(context, isMobile: false),
              _buildMapTab(context, isMobile: false),
            ],
          ),
        ),
      ],
    );
  }

  void _showQuickActionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Actions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_alert),
              title: const Text('Create Alert'),
              onTap: () {
                Navigator.pop(context);
                // Add create alert functionality
              },
            ),
            ListTile(
              leading: const Icon(Icons.report),
              title: const Text('File Report'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const EFIRFormScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.search),
              title: const Text('Search Tourist'),
              onTap: () {
                Navigator.pop(context);
                _showSearchDialog(context);
              },
            ),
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

  void _showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Tourist'),
        content: TextField(
          controller: _idController,
          decoration: const InputDecoration(
            labelText: 'Tourist ID or Name',
            hintText: 'Enter tourist ID or name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          EnhancedButton(
            text: 'Search',
            onPressed: () {
              Navigator.pop(context);
              _searchTourist();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, {required bool isMobile}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard Overview',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Stats Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isMobile ? 2 : 4,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: isMobile ? 1.2 : 1.5,
            children: [
              _buildStatCard(
                context,
                'Active Tourists',
                '156',
                Icons.people,
                colorScheme.primary,
              ),
              _buildStatCard(
                context,
                'Emergency Alerts',
                '3',
                Icons.warning,
                colorScheme.error,
              ),
              _buildStatCard(
                context,
                'Safe Zones',
                '12',
                Icons.security,
                colorScheme.tertiary,
              ),
              _buildStatCard(
                context,
                'Patrol Units',
                '8',
                Icons.local_police,
                colorScheme.secondary,
              ),
            ],
          ),
          
          const SizedBox(height: 30),
          
          // Recent Activities
          Text(
            'Recent Activities',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 5,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.info,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text('Tourist Alert #${index + 1}'),
                  subtitle: Text('Emergency reported at location ${index + 1}'),
                  trailing: Text(
                    '${index + 1}m ago',
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingTab(BuildContext context, {required bool isMobile}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tourist Tracking',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              EnhancedButton(
                text: 'Search Tourist',
                buttonType: ButtonType.elevated,
                icon: Icons.search,
                onPressed: () => _showSearchDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          if (_touristInfo != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tourist Information',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Name', _touristInfo!['name'] ?? 'Unknown'),
                    _buildInfoRow('ID', _touristInfo!['digitalId'] ?? 'Unknown'),
                    _buildInfoRow('Phone', _touristInfo!['phone'] ?? 'Not available'),
                    _buildInfoRow('Status', _touristInfo!['status'] ?? 'Unknown'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          // Map Container
          Container(
            height: isMobile ? 300 : 400,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outline.withOpacity(0.5),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _touristLocation != null
                  ? _buildMap()
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.map,
                            size: 64,
                            color: colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Search for a tourist to view location',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsTab(BuildContext context, {required bool isMobile}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Emergency Alerts',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Alert Categories
          Row(
            children: [
              Expanded(
                child: EnhancedButton(
                  text: 'High Priority',
                  buttonType: ButtonType.filled,
                  icon: Icons.priority_high,
                  backgroundColor: colorScheme.error,
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EnhancedButton(
                  text: 'Medium Priority',
                  buttonType: ButtonType.outlined,
                  icon: Icons.warning,
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EnhancedButton(
                  text: 'Low Priority',
                  buttonType: ButtonType.text,
                  icon: Icons.info,
                  onPressed: () {},
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Alerts List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 8,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final priorities = ['High', 'Medium', 'Low'];
              final colors = [colorScheme.error, colorScheme.tertiary, colorScheme.primary];
              final icons = [Icons.emergency, Icons.warning, Icons.info];
              
              final priority = priorities[index % 3];
              final color = colors[index % 3];
              final icon = icons[index % 3];
              
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(0.1),
                    child: Icon(icon, color: color),
                  ),
                  title: Text('Emergency Alert #${index + 1}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tourist in distress at location ${index + 1}'),
                      const SizedBox(height: 4),
                      Text(
                        'Priority: $priority',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${index + 1}m ago',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      EnhancedButton(
                        text: 'Respond',
                        buttonType: ButtonType.elevated,
                        onPressed: () {},
                      ),
                    ],
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(BuildContext context, {required bool isMobile}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reports & Analytics',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Report Types
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isMobile ? 1 : 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: isMobile ? 3 : 2.5,
            children: [
              _buildReportCard(
                context,
                'Daily Reports',
                'View daily activity summaries',
                Icons.today,
                colorScheme.primary,
              ),
              _buildReportCard(
                context,
                'Safety Analytics',
                'Analyze safety patterns and trends',
                Icons.analytics,
                colorScheme.secondary,
              ),
              _buildReportCard(
                context,
                'Tourist Flow',
                'Monitor tourist movement patterns',
                Icons.trending_up,
                colorScheme.tertiary,
              ),
              _buildReportCard(
                context,
                'Incident Reports',
                'Review past incidents and responses',
                Icons.report_problem,
                colorScheme.error,
              ),
            ],
          ),
          
          const SizedBox(height: 30),
          
          // Recent Reports
          Text(
            'Recent Reports',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 6,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final reportTypes = ['Daily Summary', 'Safety Analysis', 'Incident Report'];
                final reportType = reportTypes[index % 3];
                
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.surfaceVariant,
                    child: Icon(
                      Icons.description,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  title: Text('$reportType ${index + 1}'),
                  subtitle: Text('Generated on ${DateTime.now().subtract(Duration(days: index)).toString().split(' ')[0]}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EnhancedButton(
                        text: 'View',
                        buttonType: ButtonType.text,
                        onPressed: () {},
                      ),
                      const SizedBox(width: 8),
                      EnhancedButton(
                        text: 'Download',
                        buttonType: ButtonType.outlined,
                        icon: Icons.download,
                        onPressed: () {},
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 32,
              color: color,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(BuildContext context, String title, String subtitle, IconData icon, Color color) {
    final theme = Theme.of(context);
    
    return Card(
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.1),
                radius: 24,
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  // Helper methods for enhanced functionality
  void _showAlertDetails(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('SOS Alert Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${alert['emergencyType'] ?? alert['alertType'] ?? 'Unknown'}'),
            Text('Priority: ${alert['priority'] ?? 'High'}'),
            Text('Tourist: ${alert['touristName'] ?? alert['userId'] ?? 'Unknown'}'),
            Text('Time: ${alert['timestamp'] ?? 'Unknown'}'),
            if (alert['location'] != null)
              Text('Location: ${alert['location']['address'] ?? '${alert['location']['latitude']}, ${alert['location']['longitude']}'}'),
            if (alert['description'] != null)
              Text('Description: ${alert['description']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _respondToAlert(alert);
            },
            child: Text('Respond'),
          ),
        ],
      ),
    );
  }

  void _respondToAlert(Map<String, dynamic> alert) {
    // Implement alert response logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Emergency response team dispatched for ${alert['emergencyType'] ?? 'alert'}'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showFirDetails(Map<String, dynamic> fir) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('FIR Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FIR No: ${fir['firNumber'] ?? fir['id'] ?? 'N/A'}'),
            Text('Type: ${fir['incidentType'] ?? 'Unknown'}'),
            Text('Status: ${fir['status'] ?? 'Pending'}'),
            Text('Complainant: ${fir['complainantName'] ?? 'Unknown'}'),
            Text('Filed: ${fir['filedDate'] ?? fir['timestamp'] ?? 'Unknown'}'),
            if (fir['location'] != null)
              Text('Location: ${fir['location']['address'] ?? fir['incidentLocation'] ?? 'Not specified'}'),
            if (fir['description'] != null)
              Text('Description: ${fir['description']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _updateFirStatus(Map<String, dynamic> fir, String newStatus) {
    setState(() {
      fir['status'] = newStatus;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('FIR status updated to: $newStatus'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _showAddRestrictedAreaDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Restricted Area'),
        content: Text('Feature to add new restricted areas will be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Add Restricted Area feature coming soon!')),
              );
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAreaOnMap(Map<String, dynamic> area) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Showing ${area['name']} on map'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _editRestrictedArea(Map<String, dynamic> area) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit functionality for ${area['name']} coming soon!'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _deleteRestrictedArea(Map<String, dynamic> area) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Restricted Area'),
        content: Text('Are you sure you want to delete "${area['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _restrictedAreas.remove(area);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Restricted area deleted successfully'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  // Analytics Charts
  Widget _buildIncidentTypeChart() {
    if (_incidentTypeDistribution.isEmpty) {
      return _buildEmptyChart('No incident data available');
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Incident Type Distribution',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: _incidentTypeDistribution.entries.map((entry) {
                    final index = _incidentTypeDistribution.keys.toList().indexOf(entry.key);
                    final colors = [Colors.red, Colors.orange, Colors.blue, Colors.green, Colors.purple];
                    return PieChartSectionData(
                      value: entry.value.toDouble(),
                      title: '${entry.key}\n${entry.value}',
                      color: colors[index % colors.length],
                      radius: 70,
                      titleStyle: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  }).toList(),
                  centerSpaceRadius: 40,
                  sectionsSpace: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusDistributionChart() {
    if (_statusDistribution.isEmpty) {
      return _buildEmptyChart('No status data available');
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Case Status Distribution',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _statusDistribution.values.isEmpty 
                      ? 10 
                      : _statusDistribution.values.reduce((a, b) => a > b ? a : b).toDouble() + 2,
                  barGroups: _statusDistribution.entries.map((entry) {
                    final index = _statusDistribution.keys.toList().indexOf(entry.key);
                    final colors = [Colors.orange, Colors.blue, Colors.green];
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value.toDouble(),
                          color: colors[index % colors.length],
                          width: 20,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final keys = _statusDistribution.keys.toList();
                          if (value.toInt() < keys.length) {
                            return Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                keys[value.toInt()],
                                style: TextStyle(fontSize: 12),
                              ),
                            );
                          }
                          return Text('');
                        },
                      ),
                    ),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChart(String message) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.analytics,
                size: 48,
                color: Colors.grey.shade400,
              ),
              SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
