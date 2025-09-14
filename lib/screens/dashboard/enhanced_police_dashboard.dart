import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../services/mongodb_service.dart';
import '../../services/mock_mongodb_service.dart';
import '../../widgets/navigation_components.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';

class EnhancedPoliceDashboard extends StatefulWidget {
  const EnhancedPoliceDashboard({super.key});

  @override
  State<EnhancedPoliceDashboard> createState() => _EnhancedPoliceDashboardState();
}

class _EnhancedPoliceDashboardState extends State<EnhancedPoliceDashboard> with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  // Data variables
  List<Map<String, dynamic>> _allTourists = [];
  List<Map<String, dynamic>> _activeAlerts = [];
  List<Map<String, dynamic>> _restrictedAreas = [];
  List<Map<String, dynamic>> _efirReports = [];
  List<Map<String, dynamic>> _deviceLocations = [];
  
  // UI state
  String? _error;
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  String _selectedTab = 'overview';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _initializeDashboard();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeDashboard() async {
    setState(() => _isLoading = true);
    
    try {
      if (kIsWeb) {
        await MockMongoDBService.connect();
      } else {
        if (!MongoDBService.isConnected) {
          await MongoDBService.connect();
        }
      }
      
      await _loadAllData();
      
      setState(() {
        _isLoading = false;
        _error = null;
      });
      
      _animationController.forward();
    } catch (e) {
      setState(() {
        _error = 'Dashboard initialization failed: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAllData() async {
    try {
      if (kIsWeb) {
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
      } else {
        // Real MongoDB implementation - using mock for now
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
      }
    } catch (e) {
      print('Error loading data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Police Command Center',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initializeDashboard,
            tooltip: 'Refresh Data',
          ),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: () => themeProvider.toggleTheme(),
                tooltip: 'Toggle Theme',
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoadingScreen()
          : _error != null
              ? _buildErrorScreen()
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: ResponsiveLayout(
                    mobile: _buildMobileLayout(),
                    tablet: _buildTabletLayout(),
                    desktop: _buildDesktopLayout(),
                  ),
                ),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Initializing Command Center...',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 24),
            Text(
              'Connection Error',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _initializeDashboard,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildStatsGrid(),
        const SizedBox(height: 16),
        _buildTabBar(),
        Expanded(
          child: _buildTabContent(),
        ),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _buildStatsGrid(),
              const SizedBox(height: 16),
              _buildQuickActions(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildTabBar(),
              Expanded(child: _buildTabContent()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _buildStatsGrid(),
              const SizedBox(height: 16),
              _buildQuickActions(),
              const SizedBox(height: 16),
              _buildRecentAlerts(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildTabBar(),
              Expanded(child: _buildTabContent()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: ResponsiveLayout.isMobile(context) ? 2 : 4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.5,
        children: [
          _buildStatCard(
            'Active Tourists',
            _allTourists.length.toString(),
            Icons.people,
            Theme.of(context).colorScheme.primary,
          ),
          _buildStatCard(
            'SOS Alerts',
            _activeAlerts.length.toString(),
            Icons.emergency,
            Theme.of(context).colorScheme.emergencyRed,
          ),
          _buildStatCard(
            'E-FIR Reports',
            _efirReports.length.toString(),
            Icons.report,
            Theme.of(context).colorScheme.warningOrange,
          ),
          _buildStatCard(
            'Restricted Areas',
            _restrictedAreas.length.toString(),
            Icons.warning,
            Theme.of(context).colorScheme.successGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return AnimatedButton(
      onPressed: () {
        // Handle stat card tap
      },
      backgroundColor: color.withOpacity(0.1),
      child: Card(
        elevation: 0,
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: ResponsiveLayout.isMobile(context) ? 24 : 32,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
        tabs: const [
          Tab(text: 'Map'),
          Tab(text: 'Tourists'),
          Tab(text: 'Alerts'),
          Tab(text: 'E-FIR'),
          Tab(text: 'Reports'),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildMapView(),
          _buildTouristsView(),
          _buildAlertsView(),
          _buildEFIRView(),
          _buildReportsView(),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    return Card(
      elevation: 8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: MapOptions(
            center: const LatLng(11.0765, 77.1420), // Coimbatore
            zoom: 10.0,
            maxZoom: 18.0,
            minZoom: 3.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.smarttourist.app',
            ),
            MarkerLayer(
              markers: _buildMapMarkers(),
            ),
            PolygonLayer(
              polygons: _buildRestrictedAreaPolygons(),
            ),
          ],
        ),
      ),
    );
  }

  List<Marker> _buildMapMarkers() {
    List<Marker> markers = [];
    
    // Add SOS alert markers
    for (var alert in _activeAlerts) {
      final location = alert['location'];
      if (location != null && location['coordinates'] != null) {
        final coords = location['coordinates'];
        if (coords.isNotEmpty && coords.length >= 2) {
          final lat = coords[1]?.toDouble();
          final lng = coords[0]?.toDouble();
          
          if (lat != null && lng != null) {
            markers.add(
              Marker(
                point: LatLng(lat, lng),
                width: 40,
                height: 40,
                child: Icon(
                  Icons.emergency,
                  color: Theme.of(context).colorScheme.emergencyRed,
                  size: 30,
                ),
              ),
            );
          }
        }
      }
    }
    
    // Add tourist location markers
    for (var location in _deviceLocations) {
      final coords = location['location']?['coordinates'];
      if (coords != null && coords.isNotEmpty && coords.length >= 2) {
        final lat = coords[1]?.toDouble();
        final lng = coords[0]?.toDouble();
        
        if (lat != null && lng != null) {
          markers.add(
            Marker(
              point: LatLng(lat, lng),
              width: 30,
              height: 30,
              child: Icon(
                Icons.person_pin_circle,
                color: Theme.of(context).colorScheme.primary,
                size: 25,
              ),
            ),
          );
        }
      }
    }
    
    return markers;
  }

  List<Polygon> _buildRestrictedAreaPolygons() {
    return _restrictedAreas.map((area) {
      final coordinates = area['coordinates'] as List<dynamic>?;
      if (coordinates != null && coordinates.isNotEmpty) {
        final points = coordinates.map((coord) {
          if (coord is List && coord.length >= 2) {
            final lat = coord[1]?.toDouble();
            final lng = coord[0]?.toDouble();
            if (lat != null && lng != null) {
              return LatLng(lat, lng);
            }
          }
          return null;
        }).where((point) => point != null).cast<LatLng>().toList();
        
        return Polygon(
          points: points,
          color: Theme.of(context).colorScheme.warningOrange.withOpacity(0.3),
          borderColor: Theme.of(context).colorScheme.warningOrange,
          borderStrokeWidth: 2.0,
        );
      }
      return Polygon(points: []);
    }).toList();
  }

  Widget _buildTouristsView() {
    return ListView.builder(
      itemCount: _allTourists.length,
      itemBuilder: (context, index) {
        final tourist = _allTourists[index];
        return _buildTouristCard(tourist);
      },
    );
  }

  Widget _buildTouristCard(Map<String, dynamic> tourist) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                tourist['name']?[0]?.toUpperCase() ?? 'T',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tourist['name'] ?? 'Unknown Tourist',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: ${tourist['id'] ?? 'N/A'}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Phone: ${tourist['phone'] ?? 'N/A'}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.location_on),
              onPressed: () {
                // Show tourist location on map
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsView() {
    return ListView.builder(
      itemCount: _activeAlerts.length,
      itemBuilder: (context, index) {
        final alert = _activeAlerts[index];
        return _buildAlertCard(alert);
      },
    );
  }

  Widget _buildAlertCard(Map<String, dynamic> alert) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).colorScheme.emergencyRed.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emergency,
                  color: Theme.of(context).colorScheme.emergencyRed,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    alert['emergencyType'] ?? 'Emergency Alert',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.emergencyRed,
                    ),
                  ),
                ),
                Text(
                  alert['status'] ?? 'Active',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.emergencyRed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Tourist: ${alert['touristName'] ?? 'Unknown'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              'Location: ${alert['location']?['address'] ?? 'Unknown location'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              'Time: ${alert['timestamp'] ?? 'Unknown time'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    // Handle response
                  },
                  child: const Text('Respond'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    // Handle dispatch
                  },
                  child: const Text('Dispatch Unit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEFIRView() {
    return ListView.builder(
      itemCount: _efirReports.length,
      itemBuilder: (context, index) {
        final report = _efirReports[index];
        return _buildEFIRCard(report);
      },
    );
  }

  Widget _buildEFIRCard(Map<String, dynamic> report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.report,
                  color: Theme.of(context).colorScheme.warningOrange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'E-FIR #${report['firNumber'] ?? 'Unknown'}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.warningOrange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    report['status'] ?? 'Pending',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.warningOrange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Type: ${report['incidentType'] ?? 'Unknown'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              'Complainant: ${report['complainantName'] ?? 'Unknown'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              'Location: ${report['incidentLocation'] ?? 'Unknown'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    // View details
                  },
                  child: const Text('View Details'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    // Process report
                  },
                  child: const Text('Process'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.analytics,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Reports & Analytics',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Coming Soon',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _buildQuickActionButton(
                  'Emergency Response',
                  Icons.emergency,
                  Theme.of(context).colorScheme.emergencyRed,
                  () {},
                ),
                _buildQuickActionButton(
                  'Tourist Tracking',
                  Icons.track_changes,
                  Theme.of(context).colorScheme.primary,
                  () {},
                ),
                _buildQuickActionButton(
                  'Send Alert',
                  Icons.notification_important,
                  Theme.of(context).colorScheme.warningOrange,
                  () {},
                ),
                _buildQuickActionButton(
                  'Generate Report',
                  Icons.description,
                  Theme.of(context).colorScheme.successGreen,
                  () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(String title, IconData icon, Color color, VoidCallback onTap) {
    return AnimatedButton(
      onPressed: onTap,
      backgroundColor: color.withOpacity(0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAlerts() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Alerts',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (_activeAlerts.isEmpty)
              Center(
                child: Text(
                  'No active alerts',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else
              ..._activeAlerts.take(3).map((alert) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.emergency,
                          color: Theme.of(context).colorScheme.emergencyRed,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            alert['emergencyType'] ?? 'Emergency',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}