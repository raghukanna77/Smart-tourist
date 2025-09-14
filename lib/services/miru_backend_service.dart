import 'dart:convert';
import 'package:http/http.dart' as http;

class MiruBackendService {
  // Backend server URL - update this to match your running server
  static const String baseUrl = 'http://127.0.0.1:5000';
  
  /// Digital Tourist ID model
  static Map<String, dynamic> _digitalId = {};
  
  /// Get current digital ID
  static Map<String, dynamic> get digitalId => _digitalId;
  
  /// Check if user has an active digital ID
  static bool get hasActiveId => _digitalId.isNotEmpty && _digitalId['status'] == 'active';
  
  /// Register a new tourist and generate digital ID
  static Future<Map<String, dynamic>> registerTourist({
    required String name,
    required int age,
    required String dob,
    required String kycType,
    required String kycNumber,
    required String startDate,
    required String endDate,
    required String tripItinerary,
    required String emergencyContact,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'age': age,
          'dob': dob,
          'kyc_type': kycType,
          'kyc_number': kycNumber,
          'start_date': startDate,
          'end_date': endDate,
          'trip_itinerary': tripItinerary,
          'emergency_contact': emergencyContact,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _digitalId = data;
        return {
          'success': true,
          'data': data,
          'message': 'Tourist registered successfully'
        };
      } else {
        return {
          'success': false,
          'error': 'Registration failed: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  /// End current trip
  static Future<Map<String, dynamic>> endTrip(String touristId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/end_trip'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'tourist_id': touristId,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _digitalId = {}; // Clear local ID
        return {
          'success': true,
          'data': data,
          'message': 'Trip ended successfully'
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to end trip: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  /// Verify tourist ID
  static Future<Map<String, dynamic>> verifyTourist(String touristId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/verify/$touristId'),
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
          'error': 'Verification failed: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  /// Get all tourist records (for admin/police use)
  static Future<Map<String, dynamic>> getAllTourists() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/all_tourists'),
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
          'error': 'Failed to fetch tourists: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  /// Get blockchain transactions
  static Future<Map<String, dynamic>> getBlockchainTransactions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blockchain_transactions'),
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
          'error': 'Failed to fetch transactions: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  /// Clear local digital ID (for testing)
  static void clearLocalId() {
    _digitalId = {};
  }
  
  /// Set local digital ID (for testing)
  static void setLocalId(Map<String, dynamic> id) {
    _digitalId = id;
  }
}