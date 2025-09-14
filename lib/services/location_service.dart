import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:async';

class LocationService extends ChangeNotifier {
  Position? _currentPosition;
  String? _currentAddress;
  bool _isTracking = false;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<Position>? _positionStream;
  
  // Geofencing
  final List<GeofenceArea> _geofences = [];
  final List<String> _activeGeofenceAlerts = [];

  // Getters
  Position? get currentPosition => _currentPosition;
  String? get currentAddress => _currentAddress;
  bool get isTracking => _isTracking;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<GeofenceArea> get geofences => _geofences;
  List<String> get activeGeofenceAlerts => _activeGeofenceAlerts;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Check and request location permissions
  Future<bool> requestLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        _setError('Location permissions are permanently denied. Please enable them in settings.');
        return false;
      }

      if (permission == LocationPermission.denied) {
        _setError('Location permissions are denied.');
        return false;
      }

      return true;
    } catch (e) {
      _setError('Error requesting location permission: $e');
      return false;
    }
  }

  // Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      _setError('Error checking location service: $e');
      return false;
    }
  }

  // Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      _setLoading(true);
      _setError(null);

      // Check permissions and service
      if (!await isLocationServiceEnabled()) {
        _setLoading(false);
        _setError('Location services are disabled. Please enable them.');
        return null;
      }

      if (!await requestLocationPermission()) {
        _setLoading(false);
        return null;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      _currentPosition = position;
      
      // Get address
      await _updateAddress(position);

      _setLoading(false);
      notifyListeners();
      return position;
    } catch (e) {
      _setLoading(false);
      _setError('Error getting current location: $e');
      return null;
    }
  }

  // Update address from coordinates
  Future<void> _updateAddress(Position position) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        _currentAddress = [
          placemark.street,
          placemark.subLocality,
          placemark.locality,
          placemark.subAdministrativeArea,
          placemark.administrativeArea,
          placemark.postalCode,
          placemark.country,
        ].where((element) => element != null && element.isNotEmpty).join(', ');
      }
    } catch (e) {
      _currentAddress = 'Address not available';
    }
  }

  // Start location tracking
  Future<bool> startLocationTracking({
    Duration interval = const Duration(seconds: 30),
    double distanceFilter = 10.0,
  }) async {
    try {
      if (_isTracking) {
        return true;
      }

      if (!await requestLocationPermission()) {
        return false;
      }

      _isTracking = true;
      notifyListeners();

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );

      _positionStream = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          _currentPosition = position;
          _updateAddress(position);
          _checkGeofences(position);
          notifyListeners();
        },
        onError: (error) {
          _setError('Location tracking error: $error');
          stopLocationTracking();
        },
      );

      return true;
    } catch (e) {
      _setError('Error starting location tracking: $e');
      _isTracking = false;
      notifyListeners();
      return false;
    }
  }

  // Stop location tracking
  void stopLocationTracking() {
    _positionStream?.cancel();
    _positionStream = null;
    _isTracking = false;
    notifyListeners();
  }

  // Calculate distance between two points
  double calculateDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  // Get address from coordinates
  Future<String> getAddressFromCoordinates({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        return [
          placemark.street,
          placemark.subLocality,
          placemark.locality,
          placemark.subAdministrativeArea,
          placemark.administrativeArea,
          placemark.postalCode,
          placemark.country,
        ].where((element) => element != null && element.isNotEmpty).join(', ');
      }
      
      return 'Address not found';
    } catch (e) {
      return 'Error getting address';
    }
  }

  // Get coordinates from address
  Future<Position?> getCoordinatesFromAddress(String address) async {
    try {
      final locations = await locationFromAddress(address);
      
      if (locations.isNotEmpty) {
        final location = locations.first;
        return Position(
          latitude: location.latitude,
          longitude: location.longitude,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
      }
      
      return null;
    } catch (e) {
      _setError('Error getting coordinates from address: $e');
      return null;
    }
  }

  // GEOFENCING

  // Add geofence
  void addGeofence(GeofenceArea geofence) {
    _geofences.add(geofence);
    notifyListeners();
  }

  // Remove geofence
  void removeGeofence(String id) {
    _geofences.removeWhere((geofence) => geofence.id == id);
    _activeGeofenceAlerts.remove(id);
    notifyListeners();
  }

  // Check geofences for current position
  void _checkGeofences(Position position) {
    for (final geofence in _geofences) {
      final distance = calculateDistance(
        lat1: position.latitude,
        lon1: position.longitude,
        lat2: geofence.latitude,
        lon2: geofence.longitude,
      );

      final isInside = distance <= geofence.radius;
      final wasAlerted = _activeGeofenceAlerts.contains(geofence.id);

      if (geofence.type == GeofenceType.enter && isInside && !wasAlerted) {
        _activeGeofenceAlerts.add(geofence.id);
        _triggerGeofenceAlert(geofence, GeofenceEvent.enter);
      } else if (geofence.type == GeofenceType.exit && !isInside && wasAlerted) {
        _activeGeofenceAlerts.remove(geofence.id);
        _triggerGeofenceAlert(geofence, GeofenceEvent.exit);
      } else if (geofence.type == GeofenceType.dwell && isInside) {
        if (!wasAlerted) {
          _activeGeofenceAlerts.add(geofence.id);
          _triggerGeofenceAlert(geofence, GeofenceEvent.dwell);
        }
      }
    }
  }

  // Trigger geofence alert
  void _triggerGeofenceAlert(GeofenceArea geofence, GeofenceEvent event) {
    // This can be connected to notification service or callback
    if (kDebugMode) {
      print('Geofence Alert: ${geofence.name} - ${event.toString()}');
    }
  }

  // LOCATION HISTORY

  final List<LocationHistory> _locationHistory = [];
  
  List<LocationHistory> get locationHistory => _locationHistory;

  // Add location to history
  void addToHistory(Position position, String? address) {
    _locationHistory.add(LocationHistory(
      position: position,
      address: address ?? 'Unknown',
      timestamp: DateTime.now(),
    ));

    // Keep only last 100 locations
    if (_locationHistory.length > 100) {
      _locationHistory.removeAt(0);
    }
  }

  // Clear location history
  void clearHistory() {
    _locationHistory.clear();
    notifyListeners();
  }

  // EMERGENCY LOCATION

  // Get high-accuracy emergency location
  Future<Position?> getEmergencyLocation() async {
    try {
      _setLoading(true);
      _setError(null);

      if (!await requestLocationPermission()) {
        _setLoading(false);
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 15),
      );

      _currentPosition = position;
      await _updateAddress(position);

      _setLoading(false);
      notifyListeners();
      return position;
    } catch (e) {
      _setLoading(false);
      _setError('Error getting emergency location: $e');
      return null;
    }
  }

  @override
  void dispose() {
    stopLocationTracking();
    super.dispose();
  }
}

// Geofence models
enum GeofenceType { enter, exit, dwell }
enum GeofenceEvent { enter, exit, dwell }

class GeofenceArea {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radius; // in meters
  final GeofenceType type;
  final String description;
  final bool isActive;

  GeofenceArea({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.type,
    this.description = '',
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'type': type.toString().split('.').last,
      'description': description,
      'isActive': isActive,
    };
  }

  factory GeofenceArea.fromMap(Map<String, dynamic> map) {
    return GeofenceArea(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      radius: map['radius']?.toDouble() ?? 100.0,
      type: GeofenceType.values.firstWhere(
        (e) => e.toString().split('.').last == map['type'],
        orElse: () => GeofenceType.enter,
      ),
      description: map['description'] ?? '',
      isActive: map['isActive'] ?? true,
    );
  }
}

  // Get position stream for real-time location updates
  Stream<Position>? getPositionStream() {
    return _positionStream;
  }

  // Get location name from coordinates
  Future<String> getLocationName(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return '${place.name ?? ''}, ${place.locality ?? ''}, ${place.country ?? ''}';
      }
      return 'Unknown Location';
    } catch (e) {
      debugPrint('Error getting location name: $e');
      return 'Unknown Location';
    }
  }
}

class LocationHistory {
  final Position position;
  final String address;
  final DateTime timestamp;

  LocationHistory({
    required this.position,
    required this.address,
    required this.timestamp,
  });
}
