import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:vibration/vibration.dart';
import 'dart:async';
import 'dart:math' as math;
import '../services/location_service.dart';
import '../services/haptic_service.dart';
import '../services/ai_service.dart';
import '../models/location_data.dart';
import '../models/safe_zone.dart';

class LocationTrackingWidget extends StatefulWidget {
  const LocationTrackingWidget({Key? key}) : super(key: key);

  @override
  State<LocationTrackingWidget> createState() => _LocationTrackingWidgetState();
}

class _LocationTrackingWidgetState extends State<LocationTrackingWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _accuracyController;
  late AnimationController _routeController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _accuracyAnimation;
  
  final LocationService _locationService = LocationService();
  final HapticService _hapticService = HapticService();
  final AIService _aiService = AIService();
  final MapController _mapController = MapController();

  StreamSubscription<Position>? _positionStream;
  Position? _currentPosition;
  List<LatLng> _routePoints = [];
  List<SafeZone> _safeZones = [];
  List<LocationData> _locationHistory = [];
  
  bool _isTracking = false;
  bool _isLocationPermissionGranted = false;
  double _travelDistance = 0.0;
  int _visitedPlaces = 0;
  String _currentLocation = 'Unknown';
  
  // Safety metrics
  double _safetyScore = 85.0;
  bool _isInSafeZone = true;
  String _nearestSafeZone = 'Tourist Center';
  double _distanceToSafeZone = 0.2;

  // AI-powered features
  List<String> _aiInsights = [];
  Map<String, dynamic> _areaAnalysis = {};

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _requestLocationPermission();
    _loadSafeZones();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _accuracyController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _routeController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _accuracyAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _accuracyController,
      curve: Curves.elasticOut,
    ));

    _pulseController.repeat(reverse: true);
  }

  Future<void> _requestLocationPermission() async {
    final permission = await _locationService.requestLocationPermission();
    setState(() {
      _isLocationPermissionGranted = permission;
    });

    if (permission) {
      _startLocationTracking();
    }
  }

  void _loadSafeZones() {
    // Sample safe zones - in production, these would come from a backend
    _safeZones = [
      SafeZone(
        id: '1',
        name: 'Tourist Information Center',
        position: LatLng(28.6139, 77.2090),
        radius: 500,
        type: SafeZoneType.touristCenter,
        facilities: ['Police', 'Medical', 'Information'],
      ),
      SafeZone(
        id: '2',
        name: 'Railway Station',
        position: LatLng(28.6129, 77.2295),
        radius: 300,
        type: SafeZoneType.transport,
        facilities: ['Security', 'CCTV', 'Help Desk'],
      ),
      SafeZone(
        id: '3',
        name: 'Hotel District',
        position: LatLng(28.6304, 77.2177),
        radius: 400,
        type: SafeZoneType.accommodation,
        facilities: ['24/7 Reception', 'Security'],
      ),
    ];
  }

  void _startLocationTracking() {
    if (!_isLocationPermissionGranted) return;

    setState(() {
      _isTracking = true;
    });

    _positionStream = _locationService.getPositionStream().listen(
      (Position position) {
        _updateLocation(position);
      },
      onError: (error) {
        _handleLocationError(error);
      },
    );

    _accuracyController.forward();
    await HapticService.lightImpact();
  }

  void _stopLocationTracking() {
    _positionStream?.cancel();
    setState(() {
      _isTracking = false;
    });
    await HapticService.lightImpact();
  }

  void _updateLocation(Position position) {
    if (_currentPosition != null) {
      final distance = Geolocator.distanceBetween(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        position.latitude,
        position.longitude,
      );
      
      setState(() {
        _travelDistance += distance;
      });
    }

    setState(() {
      _currentPosition = position;
      _routePoints.add(LatLng(position.latitude, position.longitude));
    });

    // Add to location history
    _locationHistory.add(LocationData(
      position: LatLng(position.latitude, position.longitude),
      timestamp: DateTime.now(),
      accuracy: position.accuracy,
      speed: position.speed,
    ));

    _updateSafetyMetrics();
    _updateLocationName();
    _performAIAnalysis();

    // Update map center
    _mapController.move(
      LatLng(position.latitude, position.longitude),
      _mapController.zoom,
    );
  }

  void _updateSafetyMetrics() {
    if (_currentPosition == null) return;

    final currentLatLng = LatLng(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
    );

    // Check if in safe zone
    bool inSafeZone = false;
    double minDistance = double.infinity;
    String nearestZone = 'Unknown';

    for (final zone in _safeZones) {
      final distance = Geolocator.distanceBetween(
        currentLatLng.latitude,
        currentLatLng.longitude,
        zone.position.latitude,
        zone.position.longitude,
      );

      if (distance < zone.radius) {
        inSafeZone = true;
      }

      if (distance < minDistance) {
        minDistance = distance;
        nearestZone = zone.name;
      }
    }

    setState(() {
      _isInSafeZone = inSafeZone;
      _nearestSafeZone = nearestZone;
      _distanceToSafeZone = minDistance / 1000; // Convert to km
      
      // Calculate safety score based on various factors
      _safetyScore = _calculateSafetyScore();
    });
  }

  double _calculateSafetyScore() {
    double score = 50.0; // Base score
    
    // Safe zone proximity bonus
    if (_isInSafeZone) {
      score += 30.0;
    } else if (_distanceToSafeZone < 1.0) {
      score += 20.0;
    } else if (_distanceToSafeZone < 5.0) {
      score += 10.0;
    }

    // Time of day factor
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour <= 20) {
      score += 15.0; // Daytime bonus
    } else {
      score -= 10.0; // Nighttime penalty
    }

    // Speed factor (too fast might be unsafe)
    if (_currentPosition != null && _currentPosition!.speed > 0) {
      final speedKmh = _currentPosition!.speed * 3.6;
      if (speedKmh > 80) {
        score -= 15.0;
      } else if (speedKmh > 50) {
        score -= 5.0;
      }
    }

    return math.max(0, math.min(100, score));
  }

  Future<void> _updateLocationName() async {
    if (_currentPosition == null) return;

    try {
      final locationName = await _locationService.getLocationName(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
      
      setState(() {
        _currentLocation = locationName;
      });
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _performAIAnalysis() async {
    if (_currentPosition == null) return;

    try {
      final analysis = await _aiService.analyzeLocation(
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        _locationHistory,
      );

      setState(() {
        _areaAnalysis = analysis;
        _aiInsights = analysis['insights'] ?? [];
      });
    } catch (e) {
      // Handle error silently
    }
  }

  void _handleLocationError(dynamic error) {
    setState(() {
      _isTracking = false;
    });
    
    await HapticService.heavyImpact();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Location error: $error'),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _accuracyController.dispose();
    _routeController.dispose();
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: double.infinity,
      borderRadius: 20,
      blur: 20,
      alignment: Alignment.topCenter,
      border: 2,
      linearGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.green.withOpacity(0.1),
          Colors.blue.withOpacity(0.05),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [
          Colors.green.withOpacity(0.3),
          Colors.blue.withOpacity(0.2),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLocationPermissionGranted
                ? _buildMapView()
                : _buildPermissionRequest(),
          ),
          _buildBottomSheet(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _isTracking ? _pulseAnimation.value : 1.0,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isTracking ? Colors.green : Colors.grey,
                        boxShadow: _isTracking
                            ? [
                                BoxShadow(
                                  color: Colors.green.withOpacity(0.3),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                )
                              ]
                            : null,
                      ),
                      child: Icon(
                        Icons.my_location,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  );
                },
              ),
              
              SizedBox(width: 16),
              
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Location Tracking',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      _currentLocation,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              
              Switch(
                value: _isTracking,
                onChanged: (value) {
                  if (value) {
                    _startLocationTracking();
                  } else {
                    _stopLocationTracking();
                  }
                },
                activeColor: Colors.green,
              ),
            ],
          ),
          
          SizedBox(height: 20),
          
          // Safety metrics row
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Safety Score',
                  '${_safetyScore.toInt()}%',
                  Icons.security,
                  _getSafetyColor(_safetyScore),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'Safe Zone',
                  _isInSafeZone ? 'Inside' : '${_distanceToSafeZone.toStringAsFixed(1)}km',
                  Icons.shield,
                  _isInSafeZone ? Colors.green : Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    if (_currentPosition == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.green),
            SizedBox(height: 16),
            Text(
              'Getting your location...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          center: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          zoom: 15.0,
          maxZoom: 18.0,
          minZoom: 10.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.smarttourist.app',
          ),
          
          // Safe zones
          CircleLayer(
            circles: _safeZones.map((zone) => CircleMarker(
              point: zone.position,
              radius: zone.radius.toDouble(),
              color: Colors.green.withOpacity(0.2),
              borderColor: Colors.green,
              borderStrokeWidth: 2,
            )).toList(),
          ),
          
          // Route polyline
          if (_routePoints.length > 1)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: _routePoints,
                  strokeWidth: 4.0,
                  color: Colors.blue,
                ),
              ],
            ),
          
          // Current location marker
          MarkerLayer(
            markers: [
              Marker(
                width: 20.0,
                height: 20.0,
                point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                child: AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.blue,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              // Safe zone markers
              ..._safeZones.map((zone) => Marker(
                width: 30.0,
                height: 30.0,
                point: zone.position,
                child: Container(
                  child: Icon(
                    _getSafeZoneIcon(zone.type),
                    color: Colors.green,
                    size: 30,
                  ),
                ),
              )).toList(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRequest() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_off,
            color: Colors.white70,
            size: 64,
          ),
          SizedBox(height: 20),
          Text(
            'Location Permission Required',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Please enable location services to track your safety',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontFamily: 'Inter',
            ),
          ),
          SizedBox(height: 30),
          ElevatedButton(
            onPressed: _requestLocationPermission,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Grant Permission',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          // Statistics row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Distance',
                  '${(_travelDistance / 1000).toStringAsFixed(1)} km',
                  Icons.directions_walk,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Duration',
                  _formatDuration(),
                  Icons.access_time,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Accuracy',
                  '${_currentPosition?.accuracy.toInt() ?? 0}m',
                  Icons.gps_fixed,
                ),
              ),
            ],
          ),
          
          if (_aiInsights.isNotEmpty) ...[
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.purple.withOpacity(0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.psychology, color: Colors.purple, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'AI Insights',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    _aiInsights.first,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Color _getSafetyColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  IconData _getSafeZoneIcon(SafeZoneType type) {
    switch (type) {
      case SafeZoneType.touristCenter:
        return Icons.info;
      case SafeZoneType.transport:
        return Icons.train;
      case SafeZoneType.accommodation:
        return Icons.hotel;
      case SafeZoneType.medical:
        return Icons.local_hospital;
      case SafeZoneType.police:
        return Icons.local_police;
      default:
        return Icons.place;
    }
  }

  String _formatDuration() {
    if (!_isTracking || _locationHistory.isEmpty) return '0:00';
    
    final duration = DateTime.now().difference(_locationHistory.first.timestamp);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }
}
