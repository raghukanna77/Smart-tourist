import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';

class TouristMapScreen extends StatefulWidget {
  const TouristMapScreen({super.key});

  @override
  State<TouristMapScreen> createState() => _TouristMapScreenState();
}

class _TouristMapScreenState extends State<TouristMapScreen> {
  late MapController _mapController;
  LatLng? currentLocation;
  StreamSubscription<Position>? _locationSubscription;
  
  bool _isLoading = true;
  bool _locationServiceEnabled = false;
  bool _permissionGranted = false;
  String? _errorMessage;
  
  // Location accuracy and tracking
  double? _accuracy;
  double? _altitude;
  double? _speed;
  DateTime? _lastLocationUpdate;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeLocation();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationServiceEnabled = false;
          _isLoading = false;
          _errorMessage = 'Location services are disabled. Please enable location services.';
        });
        return;
      }

      setState(() {
        _locationServiceEnabled = true;
      });

      // Request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _permissionGranted = false;
            _isLoading = false;
            _errorMessage = 'Location permission denied. Please grant location permission.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _permissionGranted = false;
          _isLoading = false;
          _errorMessage = 'Location permission permanently denied. Please enable location in settings.';
        });
        return;
      }

      setState(() {
        _permissionGranted = true;
      });

      // Get current location
      await _getCurrentLocation();
      
      // Start location tracking
      _startLocationTracking();

    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error initializing location: $e';
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        currentLocation = LatLng(position.latitude, position.longitude);
        _accuracy = position.accuracy;
        _altitude = position.altitude;
        _speed = position.speed;
        _lastLocationUpdate = DateTime.now();
        _isLoading = false;
      });

      // Move map to current location
      if (currentLocation != null) {
        _mapController.move(currentLocation!, 15.0);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to get current location: $e';
      });
    }
  }

  void _startLocationTracking() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Update when moved 5 meters
    );

    _locationSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        setState(() {
          currentLocation = LatLng(position.latitude, position.longitude);
          _accuracy = position.accuracy;
          _altitude = position.altitude;
          _speed = position.speed;
          _lastLocationUpdate = DateTime.now();
        });
      },
      onError: (error) {
        print('Location tracking error: $error');
        _showSnackBar('Location tracking error: $error', isError: true);
      },
    );
  }

  void _centerOnCurrentLocation() {
    if (currentLocation != null) {
      _mapController.move(currentLocation!, 16.0);
      _showSnackBar('Centered on your location');
    } else {
      _showSnackBar('Location not available', isError: true);
    }
  }

  void _refreshLocation() {
    _getCurrentLocation();
    _showSnackBar('Refreshing location...');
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

  String _formatLastUpdate() {
    if (_lastLocationUpdate == null) return 'Never';
    
    final now = DateTime.now();
    final difference = now.difference(_lastLocationUpdate!);
    
    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s ago';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else {
      return '${difference.inHours}h ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tourist Map - My Location"),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _refreshLocation,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Location',
          ),
          IconButton(
            onPressed: _centerOnCurrentLocation,
            icon: const Icon(Icons.my_location),
            tooltip: 'Center on My Location',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Getting your location...'),
                ],
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_off,
                          size: 64,
                          color: Colors.red.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _initializeLocation,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: () {
                            Geolocator.openLocationSettings();
                          },
                          icon: const Icon(Icons.settings),
                          label: const Text('Open Settings'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Location info bar
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.green.shade50,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.my_location, color: Colors.green.shade700),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  currentLocation != null
                                      ? 'Lat: ${currentLocation!.latitude.toStringAsFixed(6)}, '
                                        'Lng: ${currentLocation!.longitude.toStringAsFixed(6)}'
                                      : 'Location not available',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildInfoChip(
                                'Accuracy', 
                                _accuracy != null ? '${_accuracy!.toStringAsFixed(0)}m' : 'N/A',
                                Icons.center_focus_strong,
                              ),
                              _buildInfoChip(
                                'Speed', 
                                _speed != null ? '${(_speed! * 3.6).toStringAsFixed(1)} km/h' : 'N/A',
                                Icons.speed,
                              ),
                              _buildInfoChip(
                                'Updated', 
                                _formatLastUpdate(),
                                Icons.access_time,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Map
                    Expanded(
                      child: currentLocation == null
                          ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 16),
                                  Text('Waiting for location...'),
                                ],
                              ),
                            )
                          : FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: currentLocation!,
                                initialZoom: 15,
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
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: currentLocation!,
                                      width: 60,
                                      height: 60,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 3),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.green.withOpacity(0.5),
                                              blurRadius: 10,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.my_location,
                                          size: 30,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // Accuracy circle
                                if (_accuracy != null && _accuracy! < 100)
                                  CircleLayer(
                                    circles: [
                                      CircleMarker(
                                        point: currentLocation!,
                                        radius: _accuracy!,
                                        useRadiusInMeter: true,
                                        color: Colors.blue.withOpacity(0.1),
                                        borderColor: Colors.blue.withOpacity(0.3),
                                        borderStrokeWidth: 1,
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
      floatingActionButton: currentLocation != null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton(
                  heroTag: "refresh",
                  onPressed: _refreshLocation,
                  backgroundColor: Colors.blue,
                  child: const Icon(Icons.refresh, color: Colors.white),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: "center",
                  onPressed: _centerOnCurrentLocation,
                  backgroundColor: Colors.green,
                  child: const Icon(Icons.my_location, color: Colors.white),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: "sos",
                  onPressed: () {
                    _showSOSDialog();
                  },
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.emergency, color: Colors.white),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildInfoChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.green.shade600),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.green.shade700,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.green.shade600,
            ),
          ),
        ],
      ),
    );
  }

  void _showSOSDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.emergency, color: Colors.red),
            SizedBox(width: 8),
            Text('Emergency SOS'),
          ],
        ),
        content: const Text(
          'Are you in an emergency situation? This will send your current location to the police and emergency services.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _sendSOSAlert();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );
  }

  void _sendSOSAlert() {
    if (currentLocation != null) {
      // In a real app, this would send the SOS to authorities
      _showSnackBar('SOS Alert sent! Emergency services have been notified of your location.');
      
      // You could integrate with Firebase here to send real SOS alerts
      // FirebaseFirestore.instance.collection('sos_alerts').add({
      //   'location': {
      //     'latitude': currentLocation!.latitude,
      //     'longitude': currentLocation!.longitude,
      //   },
      //   'timestamp': DateTime.now().toIso8601String(),
      //   'touristId': 'current_user_id',
      //   'status': 'active',
      //   'type': 'emergency',
      // });
    } else {
      _showSnackBar('Cannot send SOS: Location not available', isError: true);
    }
  }
}