import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

enum EmergencyType { medical, police, fire, general }

class EmergencySOSWidget extends StatefulWidget {
  const EmergencySOSWidget({Key? key}) : super(key: key);

  @override
  State<EmergencySOSWidget> createState() => _EmergencySOSWidgetState();
}

class _EmergencySOSWidgetState extends State<EmergencySOSWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  
  int _countdown = 5;
  bool _isCountdownActive = false;
  bool _isEmergencyTriggered = false;
  EmergencyType _selectedType = EmergencyType.medical;
  Position? _currentLocation;
  String _locationText = "Getting location...";
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _getCurrentLocation();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationText = "Location services disabled";
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationText = "Location permission denied";
          });
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      setState(() {
        _currentLocation = position;
        _locationText = "Lat: ${position.latitude.toStringAsFixed(6)}, "
                       "Long: ${position.longitude.toStringAsFixed(6)}";
      });
    } catch (e) {
      setState(() {
        _locationText = "Location unavailable";
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: 600,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.red.withOpacity(0.5),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 5,
            ),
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
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Emergency SOS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.close, color: Colors.white),
            ),
          ],
        ),
        
        SizedBox(height: 20),
        
        // Warning
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'This will alert emergency services and your contacts',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        
        SizedBox(height: 24),
        
        // Location Display
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on, color: Colors.blue),
                  SizedBox(width: 8),
                  Text(
                    'Current Location',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                _locationText,
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _shareLocation,
                icon: Icon(Icons.share_location),
                label: Text('Share Location'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        
        SizedBox(height: 24),
        
        // Emergency Type Selection
        Text(
          'Select Emergency Type',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        
        SizedBox(height: 16),
        
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildEmergencyTypeCard(
              EmergencyType.medical,
              'Medical',
              Icons.local_hospital,
              Colors.red,
            ),
            _buildEmergencyTypeCard(
              EmergencyType.police,
              'Police',
              Icons.local_police,
              Colors.blue,
            ),
            _buildEmergencyTypeCard(
              EmergencyType.fire,
              'Fire',
              Icons.local_fire_department,
              Colors.orange,
            ),
            _buildEmergencyTypeCard(
              EmergencyType.general,
              'General',
              Icons.emergency,
              Colors.purple,
            ),
          ],
        ),
        
        SizedBox(height: 24),
        
        // SOS Button
        GestureDetector(
          onTap: _startCountdown,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.1),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.emergency,
                        color: Colors.white,
                        size: 40,
                      ),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyTypeCard(
    EmergencyType type,
    String title,
    IconData icon,
    Color color,
  ) {
    bool isSelected = _selectedType == type;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
        HapticFeedback.lightImpact();
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected 
              ? color.withOpacity(0.3) 
              : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected 
                ? color 
                : Colors.white.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : Colors.white70,
              size: 32,
            ),
            SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownInterface() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Emergency SOS Activating',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: 32),
        
        Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.red.withOpacity(0.2),
            border: Border.all(color: Colors.red, width: 4),
          ),
          child: Center(
            child: Text(
              _countdown.toString(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 80,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        
        SizedBox(height: 32),
        
        Text(
          'Tap CANCEL to stop',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
          ),
        ),
        
        SizedBox(height: 24),
        
        ElevatedButton(
          onPressed: _cancelCountdown,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey,
            padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
          child: Text(
            'CANCEL',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyTriggeredInterface() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.check_circle,
          color: Colors.green,
          size: 80,
        ),
        
        SizedBox(height: 24),
        
        Text(
          'Emergency Alert Sent!',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: 16),
        
        Text(
          'Emergency services and your contacts have been notified.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: 24),
        
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                'Your Location:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                _locationText,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
        
        SizedBox(height: 32),
        
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
          child: Text(
            'Close',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _startCountdown() {
    setState(() {
      _isCountdownActive = true;
      _countdown = 5;
    });

    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        _countdown--;
      });

      HapticFeedback.heavyImpact();

      if (_countdown <= 0) {
        timer.cancel();
        _triggerEmergency();
      }
    });
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _isCountdownActive = false;
      _countdown = 5;
    });
    HapticFeedback.lightImpact();
  }

  void _triggerEmergency() {
    setState(() {
      _isCountdownActive = false;
      _isEmergencyTriggered = true;
    });

    HapticFeedback.heavyImpact();
    
    // Here you would normally send the emergency alert
    _sendEmergencyAlert();
  }

  void _sendEmergencyAlert() {
    // Simulate sending emergency alert
    print('Emergency alert sent!');
    print('Type: ${_selectedType.toString()}');
    print('Location: $_locationText');
  }

  void _shareLocation() {
    if (_currentLocation != null) {
      final String locationMessage = 
          'My current location: https://maps.google.com/?q=${_currentLocation!.latitude},${_currentLocation!.longitude}';
      
      // Here you would use the share package
      print('Sharing location: $locationMessage');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location copied: $_locationText'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location not available'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
