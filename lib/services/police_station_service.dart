import 'dart:math';
import 'package:flutter/foundation.dart';
import 'mongodb_service.dart';
import 'mock_mongodb_service.dart';

class PoliceStationService {
  static final PoliceStationService _instance = PoliceStationService._internal();
  factory PoliceStationService() => _instance;
  PoliceStationService._internal();

  // Predefined police stations with their coverage areas
  static final List<Map<String, dynamic>> _policeStations = [
    {
      'stationId': 'PS001',
      'name': 'Coimbatore Central Police Station',
      'address': 'Town Hall Road, Coimbatore, Tamil Nadu',
      'latitude': 11.0765,
      'longitude': 77.1420,
      'jurisdiction': 'Central Coimbatore',
      'contactNumber': '+91-422-2345-6789',
      'officerInCharge': 'Inspector Rajesh Kumar',
      'responseTeams': ['Alpha Team', 'Bravo Team'],
      'coverageRadiusKm': 15.0,
      'facilities': ['Emergency Response', 'Tourist Help Desk', 'Medical Aid'],
    },
    {
      'stationId': 'PS002', 
      'name': 'Tourist Police Station - RS Puram',
      'address': 'RS Puram, Coimbatore, Tamil Nadu',
      'latitude': 11.0034,
      'longitude': 76.9681,
      'jurisdiction': 'Tourist Areas of Coimbatore',
      'contactNumber': '+91-422-2456-7890',
      'officerInCharge': 'Inspector Priya Sharma',
      'responseTeams': ['Tourist Response Unit', 'Emergency Squad'],
      'coverageRadiusKm': 12.0,
      'facilities': ['Tourist Safety', 'Emergency Response', 'Language Support'],
    },
    {
      'stationId': 'PS003',
      'name': 'Coimbatore Airport Police Station',
      'address': 'Coimbatore International Airport, Peelamedu',
      'latitude': 11.0297,
      'longitude': 77.0436,
      'jurisdiction': 'Airport and Peelamedu Area',
      'contactNumber': '+91-422-2567-8901',
      'officerInCharge': 'Inspector Amit Patel',
      'responseTeams': ['Airport Security', 'Rapid Response'],
      'coverageRadiusKm': 10.0,
      'facilities': ['Airport Security', 'Tourist Assistance', 'Emergency Medical'],
    },
    {
      'stationId': 'PS004',
      'name': 'Ooty Police Station',
      'address': 'Upper Bazaar, Ooty, The Nilgiris, Tamil Nadu',
      'latitude': 11.3236,
      'longitude': 77.6742,
      'jurisdiction': 'Ooty Hill Station and Tourist Areas',
      'contactNumber': '+91-423-2678-9012',
      'officerInCharge': 'Inspector Sunita Desai',
      'responseTeams': ['Hill Station Patrol', 'Emergency Response'],
      'coverageRadiusKm': 20.0,
      'facilities': ['Hill Station Safety', 'Tourist Patrol', 'Emergency Response'],
    },
    {
      'stationId': 'PS005',
      'name': 'Marudhamalai Police Station',
      'address': 'Marudhamalai Temple Road, Coimbatore, Tamil Nadu',
      'latitude': 11.0608,
      'longitude': 76.8788,
      'jurisdiction': 'Temple Area and Western Coimbatore',
      'contactNumber': '+91-422-2789-0123',
      'officerInCharge': 'Inspector Vikram Singh',
      'responseTeams': ['Temple Area Patrol', 'Tourist Help'],
      'coverageRadiusKm': 14.0,
      'facilities': ['Temple Security', 'Tourist Safety', 'Emergency Response'],
    },
  ];

  /// Calculate distance between two points using Haversine formula
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371.0; // Earth's radius in kilometers
    
    double dLat = _toRadians(lat2 - lat1);
    double dLon = _toRadians(lon2 - lon1);
    
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }

  static double _toRadians(double degrees) {
    return degrees * (pi / 180.0);
  }

  /// Find the nearest police station for given coordinates
  static Map<String, dynamic>? findNearestPoliceStation(double latitude, double longitude) {
    Map<String, dynamic>? nearestStation;
    double shortestDistance = double.infinity;

    for (var station in _policeStations) {
      double distance = calculateDistance(
        latitude, 
        longitude, 
        station['latitude'], 
        station['longitude']
      );

      // Check if tourist is within station's jurisdiction
      if (distance <= station['coverageRadiusKm'] && distance < shortestDistance) {
        shortestDistance = distance;
        nearestStation = {
          ...station,
          'distanceKm': distance,
          'estimatedResponseTimeMinutes': _calculateResponseTime(distance),
        };
      }
    }

    // If no station found within jurisdiction, find the absolute nearest
    if (nearestStation == null) {
      for (var station in _policeStations) {
        double distance = calculateDistance(
          latitude, 
          longitude, 
          station['latitude'], 
          station['longitude']
        );

        if (distance < shortestDistance) {
          shortestDistance = distance;
          nearestStation = {
            ...station,
            'distanceKm': distance,
            'estimatedResponseTimeMinutes': _calculateResponseTime(distance),
            'outsideJurisdiction': true,
          };
        }
      }
    }

    return nearestStation;
  }

  static int _calculateResponseTime(double distanceKm) {
    // Base response time calculation (assuming average speed of 40 km/h in city)
    int baseTime = (distanceKm / 40 * 60).round(); // Convert to minutes
    
    // Add processing time
    int processingTime = 3; // 3 minutes for alert processing and dispatch
    
    // Traffic factor (assume 1.5x during peak hours)
    double trafficFactor = 1.3;
    
    return (baseTime * trafficFactor + processingTime).round();
  }

  /// Route SOS alert to nearest police station
  static Future<Map<String, dynamic>> routeSOSAlert({
    required String touristId,
    required String touristName,
    required double latitude,
    required double longitude,
    required String emergencyType,
    String? additionalInfo,
  }) async {
    try {
      // Find nearest police station
      final nearestStation = findNearestPoliceStation(latitude, longitude);
      
      if (nearestStation == null) {
        throw Exception('No police station found in coverage area');
      }

      // Create SOS alert with police station routing
      final sosAlert = {
        'alertId': 'SOS${DateTime.now().millisecondsSinceEpoch}',
        'touristId': touristId,
        'touristName': touristName,
        'emergencyType': emergencyType,
        'location': {
          'latitude': latitude,
          'longitude': longitude,
          'timestamp': DateTime.now().toIso8601String(),
        },
        'routedToStation': {
          'stationId': nearestStation['stationId'],
          'stationName': nearestStation['name'],
          'distanceKm': nearestStation['distanceKm'],
          'estimatedResponseTime': nearestStation['estimatedResponseTimeMinutes'],
          'contactNumber': nearestStation['contactNumber'],
          'officerInCharge': nearestStation['officerInCharge'],
          'outsideJurisdiction': nearestStation['outsideJurisdiction'] ?? false,
        },
        'status': 'Active',
        'priority': _getEmergencyPriority(emergencyType),
        'timestamp': DateTime.now().toIso8601String(),
        'additionalInfo': additionalInfo,
        'responseTeam': null,
        'estimatedArrival': null,
      };

      // Save to database
      if (kIsWeb) {
        // For web demo, add to mock service
        MockMongoDBService.addSOSAlert(sosAlert);
      } else {
        // Save to real MongoDB
        await MongoDBService.sosAlerts.insertOne(sosAlert);
      }

      // Notify the assigned police station (in real implementation, this would send push notifications)
      await _notifyPoliceStation(nearestStation, sosAlert);

      return {
        'success': true,
        'alertId': sosAlert['alertId'],
        'nearestStation': nearestStation,
        'estimatedResponseTime': nearestStation['estimatedResponseTimeMinutes'],
        'message': 'SOS alert routed to ${nearestStation['name']}',
      };

    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'message': 'Failed to route SOS alert',
      };
    }
  }

  static String _getEmergencyPriority(String emergencyType) {
    switch (emergencyType.toLowerCase()) {
      case 'medical emergency':
      case 'assault':
      case 'kidnapping':
        return 'Critical';
      case 'theft':
      case 'harassment':
      case 'lost':
        return 'High';
      case 'help needed':
      case 'general emergency':
        return 'Medium';
      default:
        return 'High';
    }
  }

  static Future<void> _notifyPoliceStation(Map<String, dynamic> station, Map<String, dynamic> alert) async {
    // In a real implementation, this would:
    // 1. Send push notifications to police officers' devices
    // 2. Update police station dashboard
    // 3. Send SMS/WhatsApp to duty officer
    // 4. Trigger automated dispatch system
    
    print('🚨 ALERT ROUTED TO POLICE STATION 🚨');
    print('Station: ${station['name']}');
    print('Officer in Charge: ${station['officerInCharge']}');
    print('Distance: ${station['distanceKm']?.toStringAsFixed(2)} km');
    print('ETA: ${station['estimatedResponseTimeMinutes']} minutes');
    print('Alert ID: ${alert['alertId']}');
    print('Emergency Type: ${alert['emergencyType']}');
    
    // Simulate notification delay
    await Future.delayed(Duration(milliseconds: 500));
  }

  /// Get all police stations for admin/map display
  static List<Map<String, dynamic>> getAllPoliceStations() {
    return List.from(_policeStations);
  }

  /// Get police station by ID
  static Map<String, dynamic>? getPoliceStationById(String stationId) {
    try {
      return _policeStations.firstWhere((station) => station['stationId'] == stationId);
    } catch (e) {
      return null;
    }
  }

  /// Update SOS alert status (for police dashboard)
  static Future<bool> updateSOSAlertStatus({
    required String alertId,
    required String newStatus,
    String? responseTeam,
    String? estimatedArrival,
    String? notes,
  }) async {
    try {
      final updateData = {
        'status': newStatus,
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      if (responseTeam != null) updateData['responseTeam'] = responseTeam;
      if (estimatedArrival != null) updateData['estimatedArrival'] = estimatedArrival;
      if (notes != null) updateData['notes'] = notes;

      if (kIsWeb) {
        // Update mock data
        MockMongoDBService.updateSOSAlert(alertId, updateData);
      } else {
        // Update in MongoDB
        await MongoDBService.sosAlerts.updateOne(
          {'alertId': alertId},
          {'\$set': updateData},
        );
      }

      return true;
    } catch (e) {
      print('Error updating SOS alert: $e');
      return false;
    }
  }

  /// Get active alerts for a specific police station
  static Future<List<Map<String, dynamic>>> getAlertsForStation(String stationId) async {
    try {
      if (kIsWeb) {
        return MockMongoDBService.getSOSAlertsForStation(stationId);
      } else {
        final alerts = await MongoDBService.sosAlerts.find({
          'routedToStation.stationId': stationId,
          'status': {'\$in': ['Active', 'Responded', 'En Route']}
        }).toList();
        return alerts;
      }
    } catch (e) {
      print('Error getting alerts for station: $e');
      return [];
    }
  }
}