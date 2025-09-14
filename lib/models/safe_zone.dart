import 'package:latlong2/latlong.dart';

enum SafeZoneType {
  touristCenter,
  transport,
  accommodation,
  medical,
  police,
  embassy,
  restaurant,
  shopping,
}

class SafeZone {
  final String id;
  final String name;
  final LatLng position;
  final double radius; // in meters
  final SafeZoneType type;
  final List<String> facilities;
  final String? description;
  final String? contactNumber;
  final Map<String, String>? operatingHours;
  final double? rating;
  final bool isActive;

  SafeZone({
    required this.id,
    required this.name,
    required this.position,
    required this.radius,
    required this.type,
    required this.facilities,
    this.description,
    this.contactNumber,
    this.operatingHours,
    this.rating,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'radius': radius,
      'type': type.toString(),
      'facilities': facilities,
      'description': description,
      'contactNumber': contactNumber,
      'operatingHours': operatingHours,
      'rating': rating,
      'isActive': isActive,
    };
  }

  factory SafeZone.fromJson(Map<String, dynamic> json) {
    return SafeZone(
      id: json['id'],
      name: json['name'],
      position: LatLng(json['latitude'], json['longitude']),
      radius: json['radius'],
      type: SafeZoneType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => SafeZoneType.touristCenter,
      ),
      facilities: List<String>.from(json['facilities']),
      description: json['description'],
      contactNumber: json['contactNumber'],
      operatingHours: json['operatingHours'] != null
          ? Map<String, String>.from(json['operatingHours'])
          : null,
      rating: json['rating'],
      isActive: json['isActive'] ?? true,
    );
  }

  String get typeDisplayName {
    switch (type) {
      case SafeZoneType.touristCenter:
        return 'Tourist Center';
      case SafeZoneType.transport:
        return 'Transport Hub';
      case SafeZoneType.accommodation:
        return 'Accommodation';
      case SafeZoneType.medical:
        return 'Medical Facility';
      case SafeZoneType.police:
        return 'Police Station';
      case SafeZoneType.embassy:
        return 'Embassy';
      case SafeZoneType.restaurant:
        return 'Restaurant';
      case SafeZoneType.shopping:
        return 'Shopping Area';
    }
  }
}
