import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:lottie/lottie.dart';
import '../services/ai_service.dart';
import '../services/haptic_service.dart';
import '../models/chat_message.dart';
import '../screens/chatbot_screen.dart';

class AIAssistantWidget extends StatefulWidget {
  const AIAssistantWidget({Key? key}) : super(key: key);

  @override
  State<AIAssistantWidget> createState() => _AIAssistantWidgetState();
}

class _AIAssistantWidgetState extends State<AIAssistantWidget> {
  @override
  void initState() {
    super.initState();
    // Immediately redirect to chatbot screen when AI Assistant is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pop(); // Close the modal
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ChatbotScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: const BoxDecoration(
        color: Color(0xFF0a0f2c),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4d6fff)),
            ),
            SizedBox(height: 16),
            Text(
              'Opening Chatbot...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeServices();
    _addWelcomeMessage();
  }

  void _initializeAnimations() {
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _voiceController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _slideController.forward();
  }

  Future<void> _initializeServices() async {
    await _speechToText.initialize();
    await _flutterTts.setLanguage(_selectedLanguage);
    await _flutterTts.setSpeechRate(0.8);
    await _flutterTts.setVolume(0.8);
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      text: _getWelcomeMessage(),
      isUser: false,
      timestamp: DateTime.now(),
      language: _selectedLanguage,
    ));
  }

  String _getWelcomeMessage() {
    switch (_selectedLanguage) {
      case 'hi-IN':
        return 'नमस्ते! मैं आपका AI सुरक्षा सहायक हूं। मैं आपकी यात्रा में सहायता करने के लिए यहां हूं।';
      case 'ta-IN':
        return 'வணக்கம்! நான் உங்கள் AI பாதுகாப்பு உதவியாளர். உங்கள் பயணத்தில் உதவ நான் இங்கே இருக்கிறேன்.';
      case 'te-IN':
        return 'నమస్కారం! నేను మీ AI భద్రతా సహాయకుడిని. మీ ప్రయాణంలో సహాయం చేయడానికి నేను ఇక్కడ ఉన్నాను.';
      default:
        return 'Hello! I\'m your AI Safety Assistant. I\'m here to help you stay safe during your travels. How can I assist you today?';
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _voiceController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: GlassmorphicContainer(
          width: double.infinity,
          height: double.infinity,
          borderRadius: 24,
          blur: 20,
          alignment: Alignment.topCenter,
          border: 2,
          linearGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple.withOpacity(0.1),
              Colors.blue.withOpacity(0.05),
            ],
          ),
          borderGradient: LinearGradient(
            colors: [
              Colors.purple.withOpacity(0.3),
              Colors.blue.withOpacity(0.2),
            ],
          ),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildMessagesList()),
              _buildInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          SizedBox(height: 20),
          
          Row(
            children: [
              // AI Avatar with animation
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      Colors.purple.shade400,
                      Colors.blue.shade400,
                    ],
                  ),
                ),
                child: Icon(
                  Icons.psychology,
                  color: Colors.white,
                  size: 28,
                ),
              ).animate().scale(
                delay: 200.ms,
                curve: Curves.elasticOut,
              ),
              
              SizedBox(width: 16),
              
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Safety Assistant',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      'Multi-language Support',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              
              // Language selector
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.language,
                  color: Colors.white,
                ),
                onSelected: _changeLanguage,
                itemBuilder: (context) => _supportedLanguages.entries
                    .map((entry) => PopupMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        ))
                    .toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(horizontal: 20),
      itemCount: _messages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length && _isTyping) {
          return _buildTypingIndicator();
        }
        
        final message = _messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 12,
          left: message.isUser ? 60 : 0,
          right: message.isUser ? 0 : 60,
        ),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: message.isUser
              ? Colors.blue.withOpacity(0.3)
              : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: message.isUser
                ? Colors.blue.withOpacity(0.4)
                : Colors.white.withOpacity(0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontFamily: 'Inter',
              ),
            ),
            if (!message.isUser) ...[
              SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _speakMessage(message.text),
                    child: Icon(
                      Icons.volume_up,
                      color: Colors.white70,
                      size: 16,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    _formatTimestamp(message.timestamp),
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn().slideX(
      begin: message.isUser ? 0.3 : -0.3,
      duration: 300.ms,
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 12, right: 60),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 40,
              height: 20,
              child: Lottie.asset(
                'assets/animations/typing.json',
                repeat: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          // Quick actions
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickAction('Emergency Help', Icons.emergency, () {
                  _sendQuickMessage('I need emergency assistance');
                }),
                SizedBox(width: 12),
                _buildQuickAction('Safety Tips', Icons.shield, () {
                  _sendQuickMessage('Give me safety tips for this area');
                }),
                SizedBox(width: 12),
                _buildQuickAction('Directions', Icons.directions, () {
                  _sendQuickMessage('Help me with directions');
                }),
                SizedBox(width: 12),
                _buildQuickAction('Weather', Icons.cloud, () {
                  _sendQuickMessage('What\'s the weather like?');
                }),
              ],
            ),
          ),
          
          SizedBox(height: 16),
          
          // Input field with voice button
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                  child: TextField(
                    controller: _messageController,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Ask me anything...',
                      hintStyle: TextStyle(color: Colors.white60),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: _sendMessage,
                  ),
                ),
              ),
              
              SizedBox(width: 12),
              
              // Voice input button
              GestureDetector(
                onTap: _toggleListening,
                child: AnimatedBuilder(
                  animation: _voiceController,
                  builder: (context, child) {
                    return Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isListening 
                            ? Colors.red.withOpacity(0.3)
                            : Colors.blue.withOpacity(0.3),
                        border: Border.all(
                          color: _isListening 
                              ? Colors.red.withOpacity(0.5)
                              : Colors.blue.withOpacity(0.5),
                          width: 2,
                        ),
                      ),
                      child: Transform.scale(
                        scale: _isListening 
                            ? 1.0 + (_voiceController.value * 0.1)
                            : 1.0,
                        child: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              SizedBox(width: 12),
              
              // Send button
              GestureDetector(
                onTap: () => _sendMessage(_messageController.text),
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.purple.shade400,
                        Colors.blue.shade400,
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(String text, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;

    _hapticService.lightImpact();
    
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
        language: _selectedLanguage,
      ));
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    _processMessage(text);
  }

  void _sendQuickMessage(String text) {
    _sendMessage(text);
  }

  Future<void> _processMessage(String message) async {
    try {
      // Check for emergency intent
      final isEmergency = await _aiService.detectEmergencyIntent(message);
      
      if (isEmergency) {
        _handleEmergencyIntent();
        return;
      }

      // Generate AI response
      final response = await _aiService.generateChatResponse(
        message,
        _selectedLanguage,
      );

      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
          language: _selectedLanguage,
        ));
      });

      _scrollToBottom();
      
      // Speak response if enabled
      await _speakMessage(response);

    } catch (e) {
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          text: 'I\'m sorry, I encountered an error. Please try again.',
          isUser: false,
          timestamp: DateTime.now(),
          language: _selectedLanguage,
        ));
      });
    }
  }

  void _handleEmergencyIntent() {
    setState(() {
      _isTyping = false;
      _messages.add(ChatMessage(
        text: 'I detected an emergency situation. Would you like me to activate the emergency SOS system?',
        isUser: false,
        timestamp: DateTime.now(),
        language: _selectedLanguage,
      ));
    });
    
    _hapticService.heavyImpact();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
      _voiceController.stop();
    } else {
      final available = await _speechToText.initialize();
      if (available) {
        setState(() => _isListening = true);
        _voiceController.repeat();
        
        await _speechToText.listen(
          onResult: (result) {
            if (result.finalResult) {
              _messageController.text = result.recognizedWords;
              _sendMessage(result.recognizedWords);
              _toggleListening();
            }
          },
          localeId: _selectedLanguage,
        );
      }
    }
  }

  Future<void> _speakMessage(String text) async {
    await _flutterTts.speak(text);
  }

  void _changeLanguage(String languageCode) {
    setState(() => _selectedLanguage = languageCode);
    _flutterTts.setLanguage(languageCode);
    
    // Add language change message
    _messages.add(ChatMessage(
      text: 'Language changed to ${_supportedLanguages[languageCode]}',
      isUser: false,
      timestamp: DateTime.now(),
      language: languageCode,
    ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}
