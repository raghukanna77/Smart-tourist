import 'package:cloud_firestore/cloud_firestore.dart';

enum FIRStatus { submitted, underReview, investigating, resolved, closed }

enum FIRType { theft, harassment, fraud, assault, accident, other }

class EFIRReport {
  final String id;
  final String firNumber;
  final String touristId;
  final String touristName;
  final String touristPhone;
  final FIRType type;
  final FIRStatus status;
  final String title;
  final String description;
  final FIRLocation incidentLocation;
  final DateTime incidentDateTime;
  final DateTime submittedAt;
  final List<String> evidenceUrls;
  final List<String> witnessContacts;
  final String? assignedOfficerId;
  final String? assignedOfficerName;
  final String? policeStation;
  final List<FIRUpdate> updates;
  final Map<String, dynamic> metadata;

  EFIRReport({
    required this.id,
    required this.firNumber,
    required this.touristId,
    required this.touristName,
    required this.touristPhone,
    required this.type,
    this.status = FIRStatus.submitted,
    required this.title,
    required this.description,
    required this.incidentLocation,
    required this.incidentDateTime,
    required this.submittedAt,
    this.evidenceUrls = const [],
    this.witnessContacts = const [],
    this.assignedOfficerId,
    this.assignedOfficerName,
    this.policeStation,
    this.updates = const [],
    this.metadata = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firNumber': firNumber,
      'touristId': touristId,
      'touristName': touristName,
      'touristPhone': touristPhone,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'title': title,
      'description': description,
      'incidentLocation': incidentLocation.toMap(),
      'incidentDateTime': Timestamp.fromDate(incidentDateTime),
      'submittedAt': Timestamp.fromDate(submittedAt),
      'evidenceUrls': evidenceUrls,
      'witnessContacts': witnessContacts,
      'assignedOfficerId': assignedOfficerId,
      'assignedOfficerName': assignedOfficerName,
      'policeStation': policeStation,
      'updates': updates.map((update) => update.toMap()).toList(),
      'metadata': metadata,
    };
  }

  factory EFIRReport.fromMap(Map<String, dynamic> map) {
    return EFIRReport(
      id: map['id'] ?? '',
      firNumber: map['firNumber'] ?? '',
      touristId: map['touristId'] ?? '',
      touristName: map['touristName'] ?? '',
      touristPhone: map['touristPhone'] ?? '',
      type: FIRType.values.firstWhere(
        (e) => e.toString().split('.').last == map['type'],
        orElse: () => FIRType.other,
      ),
      status: FIRStatus.values.firstWhere(
        (e) => e.toString().split('.').last == map['status'],
        orElse: () => FIRStatus.submitted,
      ),
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      incidentLocation: FIRLocation.fromMap(map['incidentLocation'] ?? {}),
      incidentDateTime: (map['incidentDateTime'] as Timestamp).toDate(),
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      evidenceUrls: List<String>.from(map['evidenceUrls'] ?? []),
      witnessContacts: List<String>.from(map['witnessContacts'] ?? []),
      assignedOfficerId: map['assignedOfficerId'],
      assignedOfficerName: map['assignedOfficerName'],
      policeStation: map['policeStation'],
      updates: (map['updates'] as List<dynamic>?)
          ?.map((update) => FIRUpdate.fromMap(update))
          .toList() ?? [],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }

  EFIRReport copyWith({
    FIRStatus? status,
    String? assignedOfficerId,
    String? assignedOfficerName,
    String? policeStation,
    List<FIRUpdate>? updates,
  }) {
    return EFIRReport(
      id: id,
      firNumber: firNumber,
      touristId: touristId,
      touristName: touristName,
      touristPhone: touristPhone,
      type: type,
      status: status ?? this.status,
      title: title,
      description: description,
      incidentLocation: incidentLocation,
      incidentDateTime: incidentDateTime,
      submittedAt: submittedAt,
      evidenceUrls: evidenceUrls,
      witnessContacts: witnessContacts,
      assignedOfficerId: assignedOfficerId ?? this.assignedOfficerId,
      assignedOfficerName: assignedOfficerName ?? this.assignedOfficerName,
      policeStation: policeStation ?? this.policeStation,
      updates: updates ?? this.updates,
      metadata: metadata,
    );
  }

  // Generate FIR number based on timestamp and location
  static String generateFIRNumber(DateTime timestamp, String stateCode) {
    final year = timestamp.year.toString();
    final month = timestamp.month.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    
    return 'FIR${stateCode}${year}${month}${day}${hour}${minute}';
  }
}

class FIRLocation {
  final double latitude;
  final double longitude;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String landmark;

  FIRLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    this.landmark = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'city': city,
      'state': state,
      'pincode': pincode,
      'landmark': landmark,
    };
  }

  factory FIRLocation.fromMap(Map<String, dynamic> map) {
    return FIRLocation(
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      pincode: map['pincode'] ?? '',
      landmark: map['landmark'] ?? '',
    );
  }
}

class FIRUpdate {
  final String id;
  final String message;
  final String updatedBy;
  final String updatedByRole; // tourist, officer, system
  final DateTime timestamp;
  final FIRStatus? statusChange;
  final List<String> attachments;

  FIRUpdate({
    required this.id,
    required this.message,
    required this.updatedBy,
    required this.updatedByRole,
    required this.timestamp,
    this.statusChange,
    this.attachments = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'message': message,
      'updatedBy': updatedBy,
      'updatedByRole': updatedByRole,
      'timestamp': Timestamp.fromDate(timestamp),
      'statusChange': statusChange?.toString().split('.').last,
      'attachments': attachments,
    };
  }

  factory FIRUpdate.fromMap(Map<String, dynamic> map) {
    return FIRUpdate(
      id: map['id'] ?? '',
      message: map['message'] ?? '',
      updatedBy: map['updatedBy'] ?? '',
      updatedByRole: map['updatedByRole'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      statusChange: map['statusChange'] != null
          ? FIRStatus.values.firstWhere(
              (e) => e.toString().split('.').last == map['statusChange'],
              orElse: () => FIRStatus.submitted,
            )
          : null,
      attachments: List<String>.from(map['attachments'] ?? []),
    );
  }
}
