import 'package:cloud_firestore/cloud_firestore.dart';

class EFIR {
  final String id;
  final String touristId;
  final String touristName;
  final String touristPhone;
  final String incidentType;
  final String description;
  final String location;
  final double latitude;
  final double longitude;
  final DateTime incidentDateTime;
  final DateTime reportedDateTime;
  final EFIRStatus status;
  final String assignedOfficer;
  final List<String> attachments; // Image/video URLs
  final List<EFIRUpdate> updates;
  final String stationCode;
  final String firNumber;
  final Map<String, dynamic> additionalDetails;

  EFIR({
    required this.id,
    required this.touristId,
    required this.touristName,
    required this.touristPhone,
    required this.incidentType,
    required this.description,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.incidentDateTime,
    required this.reportedDateTime,
    this.status = EFIRStatus.submitted,
    this.assignedOfficer = '',
    this.attachments = const [],
    this.updates = const [],
    this.stationCode = '',
    this.firNumber = '',
    this.additionalDetails = const {},
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'touristId': touristId,
      'touristName': touristName,
      'touristPhone': touristPhone,
      'incidentType': incidentType,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'incidentDateTime': Timestamp.fromDate(incidentDateTime),
      'reportedDateTime': Timestamp.fromDate(reportedDateTime),
      'status': status.toString(),
      'assignedOfficer': assignedOfficer,
      'attachments': attachments,
      'updates': updates.map((update) => update.toMap()).toList(),
      'stationCode': stationCode,
      'firNumber': firNumber,
      'additionalDetails': additionalDetails,
    };
  }

  // Create from Firestore Map
  factory EFIR.fromMap(Map<String, dynamic> map) {
    return EFIR(
      id: map['id'] ?? '',
      touristId: map['touristId'] ?? '',
      touristName: map['touristName'] ?? '',
      touristPhone: map['touristPhone'] ?? '',
      incidentType: map['incidentType'] ?? '',
      description: map['description'] ?? '',
      location: map['location'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      incidentDateTime: (map['incidentDateTime'] as Timestamp).toDate(),
      reportedDateTime: (map['reportedDateTime'] as Timestamp).toDate(),
      status: EFIRStatus.values.firstWhere(
        (e) => e.toString() == map['status'],
        orElse: () => EFIRStatus.submitted,
      ),
      assignedOfficer: map['assignedOfficer'] ?? '',
      attachments: List<String>.from(map['attachments'] ?? []),
      updates: (map['updates'] as List<dynamic>?)
              ?.map((update) => EFIRUpdate.fromMap(update))
              .toList() ??
          [],
      stationCode: map['stationCode'] ?? '',
      firNumber: map['firNumber'] ?? '',
      additionalDetails: Map<String, dynamic>.from(map['additionalDetails'] ?? {}),
    );
  }

  // Generate FIR Number
  static String generateFIRNumber(String stationCode) {
    final now = DateTime.now();
    final year = now.year.toString().substring(2);
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    final random = (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    
    return 'FIR-$stationCode-$year$month$day-$random';
  }

  EFIR copyWith({
    EFIRStatus? status,
    String? assignedOfficer,
    List<String>? attachments,
    List<EFIRUpdate>? updates,
    String? stationCode,
    String? firNumber,
    Map<String, dynamic>? additionalDetails,
  }) {
    return EFIR(
      id: id,
      touristId: touristId,
      touristName: touristName,
      touristPhone: touristPhone,
      incidentType: incidentType,
      description: description,
      location: location,
      latitude: latitude,
      longitude: longitude,
      incidentDateTime: incidentDateTime,
      reportedDateTime: reportedDateTime,
      status: status ?? this.status,
      assignedOfficer: assignedOfficer ?? this.assignedOfficer,
      attachments: attachments ?? this.attachments,
      updates: updates ?? this.updates,
      stationCode: stationCode ?? this.stationCode,
      firNumber: firNumber ?? this.firNumber,
      additionalDetails: additionalDetails ?? this.additionalDetails,
    );
  }
}

enum EFIRStatus {
  submitted,
  underReview,
  investigating,
  resolved,
  closed,
  rejected
}

class EFIRUpdate {
  final String id;
  final DateTime timestamp;
  final String officerName;
  final String officerId;
  final String message;
  final EFIRStatus newStatus;
  final List<String> attachments;

  EFIRUpdate({
    required this.id,
    required this.timestamp,
    required this.officerName,
    required this.officerId,
    required this.message,
    required this.newStatus,
    this.attachments = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': Timestamp.fromDate(timestamp),
      'officerName': officerName,
      'officerId': officerId,
      'message': message,
      'newStatus': newStatus.toString(),
      'attachments': attachments,
    };
  }

  factory EFIRUpdate.fromMap(Map<String, dynamic> map) {
    return EFIRUpdate(
      id: map['id'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      officerName: map['officerName'] ?? '',
      officerId: map['officerId'] ?? '',
      message: map['message'] ?? '',
      newStatus: EFIRStatus.values.firstWhere(
        (e) => e.toString() == map['newStatus'],
        orElse: () => EFIRStatus.submitted,
      ),
      attachments: List<String>.from(map['attachments'] ?? []),
    );
  }
}

// Predefined incident types for dropdown
class IncidentTypes {
  static const List<String> types = [
    'Theft/Robbery',
    'Lost Documents',
    'Medical Emergency',
    'Harassment',
    'Fraud/Scam',
    'Assault',
    'Traffic Accident',
    'Hotel/Accommodation Issue',
    'Tour Guide Problem',
    'Transportation Issue',
    'Other'
  ];
}
