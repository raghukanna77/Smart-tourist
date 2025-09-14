import 'package:cloud_firestore/cloud_firestore.dart';

class Tourist {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String nationality;
  final String passportNumber;
  final DateTime dateOfBirth;
  final String profileImageUrl;
  final String qrCodeData;
  final List<EmergencyContact> emergencyContacts;
  final TouristItinerary? itinerary;
  final TouristPreferences preferences;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isVerified;
  final TouristSafetyScore safetyScore;

  Tourist({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.nationality,
    required this.passportNumber,
    required this.dateOfBirth,
    this.profileImageUrl = '',
    required this.qrCodeData,
    required this.emergencyContacts,
    this.itinerary,
    required this.preferences,
    required this.createdAt,
    required this.updatedAt,
    this.isVerified = false,
    required this.safetyScore,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'nationality': nationality,
      'passportNumber': passportNumber,
      'dateOfBirth': Timestamp.fromDate(dateOfBirth),
      'profileImageUrl': profileImageUrl,
      'qrCodeData': qrCodeData,
      'emergencyContacts': emergencyContacts.map((contact) => contact.toMap()).toList(),
      'itinerary': itinerary?.toMap(),
      'preferences': preferences.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isVerified': isVerified,
      'safetyScore': safetyScore.toMap(),
    };
  }

  // Create from Firestore document
  factory Tourist.fromMap(Map<String, dynamic> map) {
    return Tourist(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      nationality: map['nationality'] ?? '',
      passportNumber: map['passportNumber'] ?? '',
      dateOfBirth: (map['dateOfBirth'] as Timestamp).toDate(),
      profileImageUrl: map['profileImageUrl'] ?? '',
      qrCodeData: map['qrCodeData'] ?? '',
      emergencyContacts: (map['emergencyContacts'] as List<dynamic>?)
          ?.map((contact) => EmergencyContact.fromMap(contact))
          .toList() ?? [],
      itinerary: map['itinerary'] != null 
          ? TouristItinerary.fromMap(map['itinerary']) 
          : null,
      preferences: TouristPreferences.fromMap(map['preferences'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      isVerified: map['isVerified'] ?? false,
      safetyScore: TouristSafetyScore.fromMap(map['safetyScore'] ?? {}),
    );
  }

  Tourist copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    String? profileImageUrl,
    List<EmergencyContact>? emergencyContacts,
    TouristItinerary? itinerary,
    TouristPreferences? preferences,
    bool? isVerified,
    TouristSafetyScore? safetyScore,
  }) {
    return Tourist(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      nationality: nationality,
      passportNumber: passportNumber,
      dateOfBirth: dateOfBirth,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      qrCodeData: qrCodeData,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      itinerary: itinerary ?? this.itinerary,
      preferences: preferences ?? this.preferences,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      isVerified: isVerified ?? this.isVerified,
      safetyScore: safetyScore ?? this.safetyScore,
    );
  }
}

class EmergencyContact {
  final String name;
  final String relationship;
  final String phoneNumber;
  final String email;

  EmergencyContact({
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    required this.email,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'relationship': relationship,
      'phoneNumber': phoneNumber,
      'email': email,
    };
  }

  factory EmergencyContact.fromMap(Map<String, dynamic> map) {
    return EmergencyContact(
      name: map['name'] ?? '',
      relationship: map['relationship'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      email: map['email'] ?? '',
    );
  }
}

class TouristItinerary {
  final List<ItineraryDestination> destinations;
  final DateTime startDate;
  final DateTime endDate;
  final String accommodationDetails;
  final String transportationDetails;

  TouristItinerary({
    required this.destinations,
    required this.startDate,
    required this.endDate,
    required this.accommodationDetails,
    required this.transportationDetails,
  });

  Map<String, dynamic> toMap() {
    return {
      'destinations': destinations.map((dest) => dest.toMap()).toList(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'accommodationDetails': accommodationDetails,
      'transportationDetails': transportationDetails,
    };
  }

  factory TouristItinerary.fromMap(Map<String, dynamic> map) {
    return TouristItinerary(
      destinations: (map['destinations'] as List<dynamic>?)
          ?.map((dest) => ItineraryDestination.fromMap(dest))
          .toList() ?? [],
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      accommodationDetails: map['accommodationDetails'] ?? '',
      transportationDetails: map['transportationDetails'] ?? '',
    );
  }
}

class ItineraryDestination {
  final String name;
  final double latitude;
  final double longitude;
  final DateTime visitDate;
  final String notes;

  ItineraryDestination({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.visitDate,
    required this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'visitDate': Timestamp.fromDate(visitDate),
      'notes': notes,
    };
  }

  factory ItineraryDestination.fromMap(Map<String, dynamic> map) {
    return ItineraryDestination(
      name: map['name'] ?? '',
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      visitDate: (map['visitDate'] as Timestamp).toDate(),
      notes: map['notes'] ?? '',
    );
  }
}

class TouristPreferences {
  final String preferredLanguage;
  final bool enableLocationSharing;
  final bool enableEmergencyAlerts;
  final bool enablePushNotifications;
  final List<String> interests;

  TouristPreferences({
    required this.preferredLanguage,
    this.enableLocationSharing = true,
    this.enableEmergencyAlerts = true,
    this.enablePushNotifications = true,
    this.interests = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'preferredLanguage': preferredLanguage,
      'enableLocationSharing': enableLocationSharing,
      'enableEmergencyAlerts': enableEmergencyAlerts,
      'enablePushNotifications': enablePushNotifications,
      'interests': interests,
    };
  }

  factory TouristPreferences.fromMap(Map<String, dynamic> map) {
    return TouristPreferences(
      preferredLanguage: map['preferredLanguage'] ?? 'en',
      enableLocationSharing: map['enableLocationSharing'] ?? true,
      enableEmergencyAlerts: map['enableEmergencyAlerts'] ?? true,
      enablePushNotifications: map['enablePushNotifications'] ?? true,
      interests: List<String>.from(map['interests'] ?? []),
    );
  }
}

class TouristSafetyScore {
  final int score; // 0-100
  final String riskLevel; // LOW, MEDIUM, HIGH
  final List<String> factors;
  final DateTime lastUpdated;

  TouristSafetyScore({
    required this.score,
    required this.riskLevel,
    required this.factors,
    required this.lastUpdated,
  });

  Map<String, dynamic> toMap() {
    return {
      'score': score,
      'riskLevel': riskLevel,
      'factors': factors,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  factory TouristSafetyScore.fromMap(Map<String, dynamic> map) {
    return TouristSafetyScore(
      score: map['score'] ?? 100,
      riskLevel: map['riskLevel'] ?? 'LOW',
      factors: List<String>.from(map['factors'] ?? []),
      lastUpdated: (map['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
