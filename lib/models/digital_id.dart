import 'package:cloud_firestore/cloud_firestore.dart';

class DigitalID {
  final String id;
  final String touristId;
  final String qrCode;
  final String verificationHash;
  final bool isActive;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final Map<String, dynamic> encryptedData;
  final List<IDVerification> verifications;

  DigitalID({
    required this.id,
    required this.touristId,
    required this.qrCode,
    required this.verificationHash,
    this.isActive = true,
    required this.issuedAt,
    required this.expiresAt,
    required this.encryptedData,
    this.verifications = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'touristId': touristId,
      'qrCode': qrCode,
      'verificationHash': verificationHash,
      'isActive': isActive,
      'issuedAt': Timestamp.fromDate(issuedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'encryptedData': encryptedData,
      'verifications': verifications.map((v) => v.toMap()).toList(),
    };
  }

  factory DigitalID.fromMap(Map<String, dynamic> map) {
    return DigitalID(
      id: map['id'] ?? '',
      touristId: map['touristId'] ?? '',
      qrCode: map['qrCode'] ?? '',
      verificationHash: map['verificationHash'] ?? '',
      isActive: map['isActive'] ?? true,
      issuedAt: (map['issuedAt'] as Timestamp).toDate(),
      expiresAt: (map['expiresAt'] as Timestamp).toDate(),
      encryptedData: Map<String, dynamic>.from(map['encryptedData'] ?? {}),
      verifications: (map['verifications'] as List<dynamic>?)
          ?.map((v) => IDVerification.fromMap(v))
          .toList() ?? [],
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => isActive && !isExpired;
}

class IDVerification {
  final String id;
  final String verifiedBy;
  final String verifierRole; // police, hotel, transport, etc.
  final DateTime verifiedAt;
  final String location;
  final String purpose;
  final bool isValid;

  IDVerification({
    required this.id,
    required this.verifiedBy,
    required this.verifierRole,
    required this.verifiedAt,
    required this.location,
    required this.purpose,
    this.isValid = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'verifiedBy': verifiedBy,
      'verifierRole': verifierRole,
      'verifiedAt': Timestamp.fromDate(verifiedAt),
      'location': location,
      'purpose': purpose,
      'isValid': isValid,
    };
  }

  factory IDVerification.fromMap(Map<String, dynamic> map) {
    return IDVerification(
      id: map['id'] ?? '',
      verifiedBy: map['verifiedBy'] ?? '',
      verifierRole: map['verifierRole'] ?? '',
      verifiedAt: (map['verifiedAt'] as Timestamp).toDate(),
      location: map['location'] ?? '',
      purpose: map['purpose'] ?? '',
      isValid: map['isValid'] ?? true,
    );
  }
}
