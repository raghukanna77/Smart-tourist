class VerificationRecord {
  final String id;
  final String verifierName;
  final DateTime timestamp;
  final bool isSuccessful;
  final String verificationMethod;
  final String? errorMessage;
  final Map<String, dynamic>? metadata;

  VerificationRecord({
    required this.id,
    required this.verifierName,
    required this.timestamp,
    required this.isSuccessful,
    required this.verificationMethod,
    this.errorMessage,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'verifierName': verifierName,
      'timestamp': timestamp.toIso8601String(),
      'isSuccessful': isSuccessful,
      'verificationMethod': verificationMethod,
      'errorMessage': errorMessage,
      'metadata': metadata,
    };
  }

  factory VerificationRecord.fromJson(Map<String, dynamic> json) {
    return VerificationRecord(
      id: json['id'],
      verifierName: json['verifierName'],
      timestamp: DateTime.parse(json['timestamp']),
      isSuccessful: json['isSuccessful'],
      verificationMethod: json['verificationMethod'],
      errorMessage: json['errorMessage'],
      metadata: json['metadata'],
    );
  }
}
