import 'package:latlong2/latlong.dart';
import '../models/chat_message.dart';
import '../models/location_data.dart';
import 'dart:math' as math;

class AIService {
  // Singleton pattern
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  // Simulated AI responses for different languages
  final Map<String, List<String>> _safetyTips = {
    'en-US': [
      'Stay in well-lit, populated areas, especially at night.',
      'Keep copies of important documents in separate locations.',
      'Share your itinerary with trusted contacts.',
      'Use reputable transportation services.',
      'Stay hydrated and protect yourself from the sun.',
      'Be aware of common tourist scams in the area.',
      'Keep emergency contacts easily accessible.',
      'Trust your instincts if something feels unsafe.',
    ],
    'hi-IN': [
      'रात में विशेष रूप से अच्छी तरह से रोशनी वाले, आबादी वाले क्षेत्रों में रहें।',
      'महत्वपूर्ण दस्तावेजों की प्रतियां अलग स्थानों पर रखें।',
      'अपना यात्रा कार्यक्रम विश्वसनीय संपर्कों के साथ साझा करें।',
      'प्रतिष्ठित परिवहन सेवाओं का उपयोग करें।',
      'हाइड्रेटेड रहें और धूप से अपनी सुरक्षा करें।',
    ],
    'ta-IN': [
      'குறிப்பாக இரவில் நன்கு வெளிச்சமான, மக்கள் நடமாட்டம் உள்ள பகுதிகளில் இருங்கள்।',
      'முக்கியமான ஆவணங்களின் நகல்களை தனித்தனி இடங்களில் வைத்திருங்கள்.',
      'உங்கள் பயணத் திட்டத்தை நம்பகமான தொடர்புகளுடன் பகிர்ந்து கொள்ளுங்கள்।',
    ],
  };

  final Map<String, List<String>> _emergencyResponses = {
    'en-US': [
      'I understand this is an emergency. I\'m here to help you.',
      'Stay calm. Let me guide you through the emergency procedures.',
      'I\'ll help you contact the appropriate emergency services.',
      'Your safety is the priority. Follow these steps carefully.',
    ],
    'hi-IN': [
      'मैं समझता हूं कि यह एक आपातकाल है। मैं आपकी मदद के लिए यहां हूं।',
      'शांत रहें। मैं आपको आपातकालीन प्रक्रियाओं के माध्यम से मार्गदर्शन करूंगा।',
      'मैं आपको उपयुक्त आपातकालीन सेवाओं से संपर्क करने में मदद करूंगा।',
    ],
  };

  final List<String> _emergencyKeywords = [
    'help', 'emergency', 'danger', 'lost', 'stolen', 'accident', 'police',
    'hospital', 'fire', 'ambulance', 'assault', 'robbery', 'injured',
    'मदद', 'आपातकाल', 'खतरा', 'खो गया', 'चोरी', 'दुर्घटना', 'पुलिस',
    'अस्पताल', 'आग', 'एम्बुलेंस', 'हमला', 'डकैती', 'घायल',
    'உதவி', 'அவசரநிலை', 'ஆபத்து', 'தொலைந்தது', 'திருட்டு', 'விபத்து',
  ];

  Future<bool> detectEmergencyIntent(String message) async {
    // Simulate AI processing delay
    await Future.delayed(Duration(milliseconds: 300));
    
    final lowerMessage = message.toLowerCase();
    return _emergencyKeywords.any((keyword) => lowerMessage.contains(keyword.toLowerCase()));
  }

  Future<String> generateChatResponse(String message, String language) async {
    // Simulate AI processing delay
    await Future.delayed(Duration(seconds: 1));
    
    final lowerMessage = message.toLowerCase();
    
    // Emergency response
    if (await detectEmergencyIntent(message)) {
      final responses = _emergencyResponses[language] ?? _emergencyResponses['en-US']!;
      return responses[math.Random().nextInt(responses.length)];
    }
    
    // Safety tips
    if (lowerMessage.contains('safety') || lowerMessage.contains('tip') || 
        lowerMessage.contains('सुरक्षा') || lowerMessage.contains('सुझाव')) {
      final tips = _safetyTips[language] ?? _safetyTips['en-US']!;
      return tips[math.Random().nextInt(tips.length)];
    }
    
    // Weather inquiry
    if (lowerMessage.contains('weather') || lowerMessage.contains('temperature') ||
        lowerMessage.contains('मौसम') || lowerMessage.contains('तापमान')) {
      return _getWeatherResponse(language);
    }
    
    // Directions
    if (lowerMessage.contains('direction') || lowerMessage.contains('way') ||
        lowerMessage.contains('दिशा') || lowerMessage.contains('रास्ता')) {
      return _getDirectionsResponse(language);
    }
    
    // Recommendations
    if (lowerMessage.contains('recommend') || lowerMessage.contains('suggest') ||
        lowerMessage.contains('सिफारिश') || lowerMessage.contains('सुझाव')) {
      return _getRecommendationResponse(language);
    }
    
    // Default response
    return _getDefaultResponse(language);
  }

  String _getWeatherResponse(String language) {
    switch (language) {
      case 'hi-IN':
        return 'आज का मौसम साफ है, तापमान 28°C है। धूप से बचने के लिए सनस्क्रीन का उपयोग करें।';
      case 'ta-IN':
        return 'இன்று வானிலை தெளிவாக உள்ளது, வெப்பநிலை 28°C. சூரிய ஒளியிலிருந்து பாதுகாக்க சன்ஸ்கிரீன் பயன்படுத்துங்கள்.';
      default:
        return 'Today\'s weather is clear with a temperature of 28°C. Don\'t forget to use sunscreen to protect from the sun.';
    }
  }

  String _getDirectionsResponse(String language) {
    switch (language) {
      case 'hi-IN':
        return 'मैं आपको सबसे सुरक्षित मार्ग दिखा सकता हूं। कृपया अपना गंतव्य बताएं।';
      case 'ta-IN':
        return 'நான் உங்களுக்கு மிகவும் பாதுகாப்பான வழியைக் காட்ட முடியும். தயவுசெய்து உங்கள் இலக்கைச் சொல்லுங்கள்.';
      default:
        return 'I can show you the safest route. Please tell me your destination.';
    }
  }

  String _getRecommendationResponse(String language) {
    switch (language) {
      case 'hi-IN':
        return 'आपके आसपास कई सुरक्षित और लोकप्रिय स्थान हैं। मैं आपको स्थानीय भोजन और दर्शनीय स्थलों की सिफारिश कर सकता हूं।';
      case 'ta-IN':
        return 'உங்கள் சுற்றுப்புறத்தில் பல பாதுகாப்பான மற்றும் பிரபலமான இடங்கள் உள்ளன. உள்ளூர் உணவு மற்றும் சுற்றுலா இடங்களை நான் பரிந்துரைக்க முடியும்.';
      default:
        return 'There are many safe and popular places around you. I can recommend local food and tourist attractions.';
    }
  }

  String _getDefaultResponse(String language) {
    final responses = {
      'en-US': [
        'I\'m here to help you stay safe during your travels. What would you like to know?',
        'How can I assist you with your safety and travel needs today?',
        'I have access to real-time safety information. How can I help?',
        'Feel free to ask me about safety tips, directions, or local recommendations.',
      ],
      'hi-IN': [
        'मैं आपकी यात्रा के दौरान सुरक्षित रहने में मदद के लिए यहां हूं। आप क्या जानना चाहेंगे?',
        'आज मैं आपकी सुरक्षा और यात्रा की जरूरतों में कैसे सहायता कर सकता हूं?',
        'मेरे पास वास्तविक समय की सुरक्षा जानकारी है। मैं कैसे मदद कर सकता हूं?',
      ],
      'ta-IN': [
        'உங்கள் பயணத்தின் போது பாதுகாப்பாக இருக்க உதவ நான் இங்கே இருக்கிறேன். நீங்கள் என்ன தெரிந்து கொள்ள விரும்புகிறீர்கள்?',
        'இன்று உங்கள் பாதுகாப்பு மற்றும் பயணத் தேவைகளில் நான் எவ்வாறு உதவ முடியும்?',
      ],
    };
    
    final languageResponses = responses[language] ?? responses['en-US']!;
    return languageResponses[math.Random().nextInt(languageResponses.length)];
  }

  Future<Map<String, dynamic>> analyzeLocation(
    LatLng position,
    List<LocationData> locationHistory,
  ) async {
    // Simulate AI analysis delay
    await Future.delayed(Duration(seconds: 2));
    
    // Generate mock analysis based on location and history
    final insights = <String>[];
    final metrics = <String, double>{};
    
    // Time-based analysis
    final hour = DateTime.now().hour;
    if (hour >= 22 || hour <= 5) {
      insights.add('It\'s nighttime. Stay in well-lit areas and use trusted transportation.');
      metrics['night_risk'] = 0.7;
    } else {
      insights.add('Good time for sightseeing. Popular tourist areas are active.');
      metrics['daytime_safety'] = 0.9;
    }
    
    // Movement pattern analysis
    if (locationHistory.length > 5) {
      final recentMovement = locationHistory.take(5).toList();
      final totalDistance = _calculateTotalDistance(recentMovement);
      
      if (totalDistance > 5000) {
        insights.add('You\'ve been moving around a lot. Take breaks and stay hydrated.');
        metrics['activity_level'] = 0.8;
      } else if (totalDistance < 100) {
        insights.add('You\'ve been stationary. Consider exploring nearby safe areas.');
        metrics['activity_level'] = 0.3;
      }
    }
    
    // Area-specific insights
    insights.add('This area has good tourist infrastructure with nearby safe zones.');
    metrics['infrastructure_score'] = 0.85;
    
    return {
      'insights': insights,
      'metrics': metrics,
      'safety_score': _calculateLocationSafety(position, hour),
      'recommendations': _generateRecommendations(position, hour),
    };
  }

  double _calculateTotalDistance(List<LocationData> locations) {
    if (locations.length < 2) return 0.0;
    
    double totalDistance = 0.0;
    for (int i = 1; i < locations.length; i++) {
      final prev = locations[i - 1].position;
      final curr = locations[i].position;
      totalDistance += _calculateDistance(prev, curr);
    }
    return totalDistance;
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371000; // meters
    final lat1Rad = point1.latitude * (math.pi / 180);
    final lat2Rad = point2.latitude * (math.pi / 180);
    final deltaLatRad = (point2.latitude - point1.latitude) * (math.pi / 180);
    final deltaLngRad = (point2.longitude - point1.longitude) * (math.pi / 180);

    final a = math.sin(deltaLatRad / 2) * math.sin(deltaLatRad / 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) *
        math.sin(deltaLngRad / 2) * math.sin(deltaLngRad / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  double _calculateLocationSafety(LatLng position, int hour) {
    double safety = 50.0; // Base safety score
    
    // Time factor
    if (hour >= 6 && hour <= 20) {
      safety += 30.0; // Daytime bonus
    } else {
      safety -= 20.0; // Nighttime penalty
    }
    
    // Simulate area-based safety (in real app, this would use actual crime data)
    final areaBonus = math.Random().nextDouble() * 20;
    safety += areaBonus;
    
    return math.max(0, math.min(100, safety));
  }

  List<String> _generateRecommendations(LatLng position, int hour) {
    final recommendations = <String>[];
    
    if (hour >= 6 && hour <= 10) {
      recommendations.add('Great time to visit outdoor attractions and markets.');
      recommendations.add('Try local breakfast specialties at nearby restaurants.');
    } else if (hour >= 11 && hour <= 14) {
      recommendations.add('Perfect time for sightseeing and photography.');
      recommendations.add('Stay hydrated and find shaded areas during peak sun.');
    } else if (hour >= 15 && hour <= 18) {
      recommendations.add('Ideal time for shopping and cultural experiences.');
      recommendations.add('Check out local cafes and street food vendors.');
    } else if (hour >= 19 && hour <= 22) {
      recommendations.add('Good time for dinner and evening entertainment.');
      recommendations.add('Stick to well-lit, populated areas for nightlife.');
    } else {
      recommendations.add('Consider returning to your accommodation.');
      recommendations.add('If you must travel, use trusted transportation services.');
    }
    
    return recommendations;
  }

  Future<double> calculateSafetyScore(Map<String, dynamic> factors) async {
    // Simulate complex AI calculation
    await Future.delayed(Duration(milliseconds: 500));
    
    double score = 50.0; // Base score
    
    // Location factor
    if (factors['isInSafeZone'] == true) {
      score += 25.0;
    }
    
    // Time factor
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour <= 20) {
      score += 15.0;
    } else {
      score -= 10.0;
    }
    
    // Crowd density factor (simulated)
    final crowdDensity = factors['crowdDensity'] ?? 0.5;
    score += crowdDensity * 10;
    
    // Weather factor (simulated)
    final weatherScore = factors['weatherScore'] ?? 0.8;
    score += weatherScore * 10;
    
    return math.max(0, math.min(100, score));
  }

  Future<List<String>> generateSafetyRecommendations(
    double safetyScore,
    String location,
  ) async {
    await Future.delayed(Duration(milliseconds: 300));
    
    final recommendations = <String>[];
    
    if (safetyScore < 50) {
      recommendations.add('Consider moving to a safer, more populated area');
      recommendations.add('Share your location with trusted contacts');
      recommendations.add('Keep emergency contacts readily available');
    } else if (safetyScore < 75) {
      recommendations.add('Stay alert and aware of your surroundings');
      recommendations.add('Avoid displaying expensive items openly');
      recommendations.add('Use well-lit paths and main roads');
    } else {
      recommendations.add('Great area for exploration and sightseeing');
      recommendations.add('Perfect time to enjoy local attractions');
      recommendations.add('Consider trying recommended local experiences');
    }
    
    return recommendations;
  }
}
