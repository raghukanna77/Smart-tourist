import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'mongodb_service.dart';

class LocationTrackingService {
  static LocationTrackingService? _instance;
  static LocationTrackingService get instance => _instance ??= LocationTrackingService._();
  LocationTrackingService._();

  // Backend URL for location API
  static const String baseUrl = 'http://127.0.0.1:5000';
  static const String _baseUrl = 'http://127.0.0.1:5000';

  StreamSubscription<Position>? _positionStream;
  String? _currentDigitalId;
  String? _currentDeviceId;
  bool _isTracking = false;
  Position? _lastKnownPosition;

  bool get isTracking => _isTracking;
  Position? get lastKnownPosition => _lastKnownPosition;

  Future<bool> startTracking(String digitalId, String deviceId) async {
    if (_isTracking) {
      await stopTracking();
    }

    try {
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permission denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permission permanently denied');
      }

      _currentDigitalId = digitalId;
      _currentDeviceId = deviceId;

      // Start listening to position changes
      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      );

      _positionStream = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          _updateLocation(position);
        },
        onError: (error) {
          print('Location tracking error: $error');
        },
      );

      _isTracking = true;
      print('Location tracking started for $digitalId');
      return true;
    } catch (e) {
      print('Failed to start location tracking: $e');
      return false;
    }
  }

  Future<void> stopTracking() async {
    if (_positionStream != null) {
      await _positionStream!.cancel();
      _positionStream = null;
    }
    _isTracking = false;
    _currentDigitalId = null;
    _currentDeviceId = null;
    print('Location tracking stopped');
  }

  Future<void> _updateLocation(Position position) async {
    if (_currentDigitalId == null || _currentDeviceId == null) return;

    try {
      await MongoDBService.updateTouristLocation(
        _currentDigitalId!,
        _currentDeviceId!,
        position.latitude,
        position.longitude,
      );
      print('Location updated: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print('Failed to update location in database: $e');
    }
  }

  Future<Position?> getCurrentLocation() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Failed to get current location: $e');
      return null;
    }
  }

  Future<bool> checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    return permission != LocationPermission.denied && 
           permission != LocationPermission.deniedForever;
  }

  Future<LocationPermission> requestLocationPermission() async {
    return await Geolocator.requestPermission();
  }

  // Enhanced methods for tourist tracking and police dashboard

  /// Update tourist location on backend server
  Future<void> _updateTouristLocationOnServer(String touristId, Position position) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/update_location'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'tourist_id': touristId,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'altitude': position.altitude,
          'speed': position.speed,
          'heading': position.heading,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode != 200) {
        print('Failed to update location on server: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating location on server: $e');
    }
  }

  /// Get specific tourist location by ID (for police dashboard)
  static Future<Map<String, dynamic>> getTouristLocation(String touristId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get_location/$touristId'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else if (response.statusCode == 404) {
        return {
          'success': false,
          'error': 'Tourist location not found',
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get location: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Get all active tourist locations (for police dashboard map)
  static Future<Map<String, dynamic>> getAllTouristLocations() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get_all_locations'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get locations: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Manually update tourist location
  static Future<Map<String, dynamic>> updateTouristLocation(
    String touristId, {
    Position? position,
  }) async {
    try {
      Position? pos = position;
      if (pos == null) {
        pos = await instance.getCurrentLocation();
        if (pos == null) {
          return {
            'success': false,
            'error': 'Could not get current location',
          };
        }
      }

      final response = await http.post(
        Uri.parse('$baseUrl/update_location'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'tourist_id': touristId,
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'accuracy': pos.accuracy,
          'altitude': pos.altitude,
          'speed': pos.speed,
          'heading': pos.heading,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Location updated successfully',
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to update location: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Search tourists near a location
  static Future<Map<String, dynamic>> searchNearbyTourists({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/search_nearby'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'radius_km': radiusKm,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to search nearby tourists: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Emergency location sharing
  static Future<Map<String, dynamic>> shareEmergencyLocation(
    String touristId,
    String emergencyType,
  ) async {
    try {
      Position? position = await instance.getCurrentLocation();
      if (position == null) {
        return {
          'success': false,
          'error': 'Could not get current location',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/emergency_location'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'tourist_id': touristId,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'emergency_type': emergencyType,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Emergency location shared successfully',
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to share emergency location: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Calculate distance between two positions
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Format distance for display
  static String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.round()}m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)}km';
    }
  }

  // Get all active emergency locations for police dashboard
  Future<List<Map<String, dynamic>>> getEmergencies() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/get-emergencies'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = json.decode(response.body);
        if (result['success']) {
          return List<Map<String, dynamic>>.from(result['data']);
        } else {
          throw Exception(result['error'] ?? 'Failed to get emergencies');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to get emergencies');
      }
    } catch (e) {
      print('Error getting emergencies: $e');
      return [];
    }
  }

  // Get all tourist locations for police dashboard
  Future<List<Map<String, dynamic>>> getAllTouristLocationsList() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/get-all-locations'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = json.decode(response.body);
        if (result['success']) {
          return List<Map<String, dynamic>>.from(result['data']);
        } else {
          throw Exception(result['error'] ?? 'Failed to get all tourist locations');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to get all tourist locations');
      }
    } catch (e) {
      print('Error getting all tourist locations: $e');
      return [];
    }
  }

  // Get specific tourist location for police dashboard
  Future<Map<String, dynamic>?> getTouristLocationData(String touristId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/get-location/$touristId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = json.decode(response.body);
        if (result['success']) {
          return result['data'];
        } else {
          throw Exception(result['error'] ?? 'Failed to get tourist location');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to get tourist location');
      }
    } catch (e) {
      print('Error getting tourist location: $e');
      return null;
    }
  }
}