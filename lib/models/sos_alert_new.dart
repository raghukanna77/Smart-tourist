import 'package:cloud_firestore/cloud_firestore.dart';


class SOSAlert {
  final String id;
  final String userEmail;
  final String userName;
  final String emergencyType; // Store as string for Firebase
  final String status;
  final String? additionalInfo;
  final Map<String, dynamic> location; // Store as map for Firebase
  final DateTime createdAt;
  final bool isResolved;

  SOSAlert({
    required this.id,
    required this.userEmail,
    required this.userName,
    required this.emergencyType,
    this.status = 'pending',
    this.additionalInfo,
    required this.location,
    required this.createdAt,
    this.isResolved = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userEmail': userEmail,
      'userName': userName,
      'emergencyType': emergencyType,
      'status': status,
      'additionalInfo': additionalInfo,
      'location': location,
      'createdAt': Timestamp.fromDate(createdAt),
      'isResolved': isResolved,
    };
  }

  factory SOSAlert.fromMap(Map<String, dynamic> map, String docId) {
    return SOSAlert(
      id: docId,
      userEmail: map['userEmail'] ?? '',
      userName: map['userName'] ?? '',
      emergencyType: map['emergencyType'] ?? 'General Emergency',
      status: map['status'] ?? 'pending',
      additionalInfo: map['additionalInfo'],
      location: Map<String, dynamic>.from(map['location'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isResolved: map['isResolved'] ?? false,
    );
  }

  SOSAlert copyWith({
    String? id,
    String? userEmail,
    String? userName,
    String? emergencyType,
    String? status,
    String? additionalInfo,
    Map<String, dynamic>? location,
    DateTime? createdAt,
    bool? isResolved,
  }) {
    return SOSAlert(
      id: id ?? this.id,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      emergencyType: emergencyType ?? this.emergencyType,
      status: status ?? this.status,
      additionalInfo: additionalInfo ?? this.additionalInfo,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}
