import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';

enum EmergencyType { medical, police, fire, general }

class EmergencySOSWidget extends StatefulWidget {
  const EmergencySOSWidget({Key? key}) : super(key: key);

  @override
  State<EmergencySOSWidget> createState() => _EmergencySOSWidgetState();
}

class _EmergencySOSWidgetState extends State<EmergencySOSWidget>
    with TickerProviderStateMixin {
  late AnimationController _countdownController;
  late AnimationController _pulseController;
  
  // Mock services - replace with actual service implementations
  final _hapticService = null; // HapticService();
  final _aiService = null; // AIService();
  final _locationService = null; // LocationService();
  final _emergencyService = null; // EmergencyService();
  
  int _countdown = 5;
  bool _isCountdownActive = false;
  bool _isEmergencyTriggered = false;
  EmergencyType _selectedType = EmergencyType.medical;
  Position? _currentLocation;
  String _locationText = "Getting location...";

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _getCurrentLocation();
  }

  void _initializeAnimations() {
    _countdownController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _waveController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _countdownController.dispose();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassmorphicContainer(
        width: double.infinity,
        height: 500,
        borderRadius: 24,
        blur: 20,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.red.withOpacity(0.1),
            Colors.red.withOpacity(0.05),
          ],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.red.withOpacity(0.3),
            Colors.red.withOpacity(0.1),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!_isCountdownActive && !_isEmergencyTriggered) ...[
                _buildEmergencyTypeSelection(),
              ] else if (_isCountdownActive) ...[
                _buildCountdownInterface(),
              ] else if (_isEmergencyTriggered) ...[
                _buildEmergencyTriggeredInterface(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyTypeSelection() {
    return Column(
      children: [
        Text(
          'Emergency Type',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ).animate().fadeIn().slideY(begin: -0.3),
        
        SizedBox(height: 24),
        
        Text(
          'Select the type of emergency assistance needed',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontFamily: 'Inter',
          ),
          textAlign: TextAlign.center,
        ).animate().fadeIn(delay: 200.ms),
        
        SizedBox(height: 32),
        
        // Emergency type buttons
        Column(
          children: EmergencyType.values.map((type) {
            return Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  setState(() => _selectedType = type);
                  _hapticService.lightImpact();
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: _selectedType == type
                        ? Colors.red.withOpacity(0.3)
                        : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedType == type
                          ? Colors.red.withOpacity(0.5)
                          : Colors.white.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _getEmergencyIcon(type),
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(width: 16),
                      Text(
                        _getEmergencyTitle(type),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                        ),
                      ),
                      Spacer(),
                      if (_selectedType == type)
                        Icon(
                          Icons.check_circle,
                          color: Colors.red.shade300,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ).animate().fadeIn(
              delay: Duration(milliseconds: 300 + (type.index * 100)),
            ).slideX(begin: 0.3);
          }).toList(),
        ),
        
        SizedBox(height: 32),
        
        // Start emergency button
        GestureDetector(
          onLongPress: _startCountdown,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.05),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.red.shade400,
                        Colors.red.shade700,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.emergency,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              );
            },
          ),
        ).animate().scale(delay: 800.ms, curve: Curves.elasticOut),
        
        SizedBox(height: 16),
        
        Text(
          'Hold to activate SOS',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontFamily: 'Inter',
          ),
        ).animate().fadeIn(delay: 1000.ms),
        
        SizedBox(height: 24),
        
        // Cancel button
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCountdownInterface() {
    return Column(
      children: [
        Text(
          'Emergency SOS Activating',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        
        SizedBox(height: 32),
        
        // Countdown circle with waves
        Stack(
          alignment: Alignment.center,
          children: [
            // Animated waves
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return CustomPaint(
                  painter: WavePainter(_waveController.value),
                  size: Size(200, 200),
                );
              },
            ),
            
            // Countdown circle
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withOpacity(0.2),
                border: Border.all(
                  color: Colors.red.withOpacity(0.5),
                  width: 3,
                ),
              ),
              child: Center(
                child: Text(
                  '$_countdown',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 72,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ),
          ],
        ),
        
        SizedBox(height: 32),
        
        Text(
          'Tap to cancel emergency call',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontFamily: 'Inter',
          ),
        ),
        
        SizedBox(height: 24),
        
        ElevatedButton(
          onPressed: _cancelCountdown,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.2),
            padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: Text(
            'CANCEL',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyTriggeredInterface() {
    return Column(
      children: [
        // Emergency icon with animation
        Lottie.asset(
          'assets/animations/emergency_alert.json',
          width: 100,
          height: 100,
          repeat: true,
        ),
        
        SizedBox(height: 24),
        
        Text(
          'Emergency Alert Sent!',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        
        SizedBox(height: 16),
        
        Text(
          'Emergency services have been notified.\nHelp is on the way.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontFamily: 'Inter',
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: 32),
        
        // Status indicators
        _buildStatusIndicator('Location Shared', true),
        _buildStatusIndicator('Emergency Contacts Notified', true),
        _buildStatusIndicator('Authorities Dispatched', true),
        
        SizedBox(height: 32),
        
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  // Call emergency services directly
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.3),
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.phone, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'CALL',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'CLOSE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusIndicator(String text, bool isComplete) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            isComplete ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isComplete ? Colors.green : Colors.white38,
            size: 20,
          ),
          SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: isComplete ? Colors.white : Colors.white70,
              fontSize: 14,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  IconData _getEmergencyIcon(EmergencyType type) {
    switch (type) {
      case EmergencyType.medical:
        return Icons.medical_services;
      case EmergencyType.police:
        return Icons.local_police;
      case EmergencyType.fire:
        return Icons.local_fire_department;
      case EmergencyType.general:
        return Icons.emergency;
    }
  }

  String _getEmergencyTitle(EmergencyType type) {
    switch (type) {
      case EmergencyType.medical:
        return 'Medical Emergency';
      case EmergencyType.police:
        return 'Police Assistance';
      case EmergencyType.fire:
        return 'Fire Emergency';
      case EmergencyType.general:
        return 'General Emergency';
    }
  }

  void _startCountdown() async {
    setState(() {
      _isCountdownActive = true;
      _countdown = 5;
    });

    _hapticService.heavyImpact();

    // AI anomaly detection
    final isLegitimate = await _aiService.detectEmergencyAnomaly();
    if (!isLegitimate) {
      // Show warning dialog
      return;
    }

    for (int i = 5; i > 0; i--) {
      if (!_isCountdownActive) return;
      
      setState(() => _countdown = i);
      _hapticService.mediumImpact();
      
      await Future.delayed(Duration(seconds: 1));
    }

    if (_isCountdownActive) {
      _triggerEmergency();
    }
  }

  void _cancelCountdown() {
    setState(() {
      _isCountdownActive = false;
      _countdown = 5;
    });
    _hapticService.lightImpact();
  }

  Future<void> _triggerEmergency() async {
    setState(() {
      _isCountdownActive = false;
      _isEmergencyTriggered = true;
    });

    _hapticService.heavyImpact();

    // Get current location
    final location = await _locationService.getCurrentLocation();
    
    // Send emergency alert
    await _emergencyService.sendEmergencyAlert(
      type: _selectedType,
      location: location,
    );

    // Trigger vibration pattern
    _hapticService.emergencyPattern();
  }
}

class WavePainter extends CustomPainter {
  final double animationValue;

  WavePainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final radius = (maxRadius * animationValue + i * 20) % maxRadius;
      final opacity = 1.0 - (radius / maxRadius);

      final paint = Paint()
        ..color = Colors.red.withOpacity(opacity * 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
