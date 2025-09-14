class SafetyMetrics {
  final double safetyScore;
  final String riskLevel;
  final List<String> activeThreats;
  final Map<String, dynamic> metrics;
  final DateTime lastUpdated;

  SafetyMetrics({
    required this.safetyScore,
    required this.riskLevel,
    required this.activeThreats,
    required this.metrics,
    required this.lastUpdated,
  });

  factory SafetyMetrics.fromJson(Map<String, dynamic> json) {
    return SafetyMetrics(
      safetyScore: json['safetyScore']?.toDouble() ?? 0.0,
      riskLevel: json['riskLevel'] ?? 'UNKNOWN',
      activeThreats: List<String>.from(json['activeThreats'] ?? []),
      metrics: json['metrics'] ?? {},
      lastUpdated: DateTime.parse(json['lastUpdated'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'safetyScore': safetyScore,
      'riskLevel': riskLevel,
      'activeThreats': activeThreats,
      'metrics': metrics,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  // Computed getters for backward compatibility with safety widget
  double get overallScore => safetyScore;
  double get locationSafety => metrics['locationSafety']?.toDouble() ?? safetyScore;
  double get crowdDensity => metrics['crowdDensity']?.toDouble() ?? 50.0;
  double get weatherRisk => metrics['weatherRisk']?.toDouble() ?? 20.0;
  double get threatLevel => metrics['threatLevel']?.toDouble() ?? (100 - safetyScore);
  List<String> get recommendations => List<String>.from(metrics['recommendations'] ?? []);
}
}

class AIInsight {
  final String id;
  final String message;
  final String type;
  final double confidence;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  AIInsight({
    required this.id,
    required this.message,
    required this.type,
    required this.confidence,
    required this.timestamp,
    required this.metadata,
  });

  factory AIInsight.fromJson(Map<String, dynamic> json) {
    return AIInsight(
      id: json['id'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'INFO',
      confidence: json['confidence']?.toDouble() ?? 0.0,
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      metadata: json['metadata'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'message': message,
      'type': type,
      'confidence': confidence,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }
}