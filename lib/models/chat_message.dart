class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String language;
  final String? audioUrl;
  final bool isTranslated;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    required this.language,
    this.audioUrl,
    this.isTranslated = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
      'language': language,
      'audioUrl': audioUrl,
      'isTranslated': isTranslated,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['text'],
      isUser: json['isUser'],
      timestamp: DateTime.parse(json['timestamp']),
      language: json['language'],
      audioUrl: json['audioUrl'],
      isTranslated: json['isTranslated'] ?? false,
    );
  }
}
