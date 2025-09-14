import 'package:latlong2/latlong.dart';

class LocationData {
  final LatLng position;
  final DateTime timestamp;
  final double accuracy;
  final double speed;
  final String? locationName;
  final Map<String, dynamic>? metadata;

  LocationData({
    required this.position,
    required this.timestamp,
    required this.accuracy,
    required this.speed,
    this.locationName,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'timestamp': timestamp.toIso8601String(),
      'accuracy': accuracy,
      'speed': speed,
      'locationName': locationName,
      'metadata': metadata,
    };
  }

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      position: LatLng(json['latitude'], json['longitude']),
      timestamp: DateTime.parse(json['timestamp']),
      accuracy: json['accuracy'],
      speed: json['speed'],
      locationName: json['locationName'],
      metadata: json['metadata'],
    );
  }
}
