enum VerificationLevel {
  basic,
  verified,
  premium,
}

class DigitalIdentity {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String nationality;
  final String dateOfBirth;
  final String passportNumber;
  final String emergencyContact;
  final DateTime createdAt;
  final VerificationLevel verificationLevel;
  final String biometricHash;
  final Map<String, dynamic>? additionalData;

  DigitalIdentity({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.nationality,
    required this.dateOfBirth,
    required this.passportNumber,
    required this.emergencyContact,
    required this.createdAt,
    required this.verificationLevel,
    required this.biometricHash,
    this.additionalData,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'nationality': nationality,
      'dateOfBirth': dateOfBirth,
      'passportNumber': passportNumber,
      'emergencyContact': emergencyContact,
      'createdAt': createdAt.toIso8601String(),
      'verificationLevel': verificationLevel.toString(),
      'biometricHash': biometricHash,
      'additionalData': additionalData,
    };
  }

  factory DigitalIdentity.fromJson(Map<String, dynamic> json) {
    return DigitalIdentity(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      nationality: json['nationality'],
      dateOfBirth: json['dateOfBirth'],
      passportNumber: json['passportNumber'],
      emergencyContact: json['emergencyContact'],
      createdAt: DateTime.parse(json['createdAt']),
      verificationLevel: VerificationLevel.values.firstWhere(
        (e) => e.toString() == json['verificationLevel'],
        orElse: () => VerificationLevel.basic,
      ),
      biometricHash: json['biometricHash'],
      additionalData: json['additionalData'],
    );
  }

  String get verificationLevelDisplayName {
    switch (verificationLevel) {
      case VerificationLevel.basic:
        return 'Basic';
      case VerificationLevel.verified:
        return 'Verified';
      case VerificationLevel.premium:
        return 'Premium';
    }
  }

  bool get isVerified => verificationLevel != VerificationLevel.basic;
}
