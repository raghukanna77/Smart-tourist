import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../services/police_station_service.dart';
import '../services/haptic_service.dart';

class EnhancedSOSWidget extends StatefulWidget {
  final String touristId;
  final String touristName;

  const EnhancedSOSWidget({
    Key? key,
    required this.touristId,
    required this.touristName,
  }) : super(key: key);

  @override
  State<EnhancedSOSWidget> createState() => _EnhancedSOSWidgetState();
}

class _EnhancedSOSWidgetState extends State<EnhancedSOSWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _scaleController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _scaleAnimation;
  
  bool _isEmergency = false;
  bool _locationFetching = false;
  String _statusMessage = 'Press and hold for emergency';
  
  final List<String> emergencyTypes = [
    'Medical Emergency',
    'Assault',
    'Theft',
    'Lost/Stranded',
    'Harassment',
    'General Emergency',
  ];
  
  String selectedEmergencyType = 'Medical Emergency';
  final TextEditingController _additionalInfoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
    _pulseController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    );
    
    _scaleController = AnimationController(
      duration: Duration(milliseconds: 200),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    _pulseController.repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scaleController.dispose();
    _additionalInfoController.dispose();
    super.dispose();
  }

  Future<void> _handleSOSPress() async {
    if (_isEmergency) return;

    await HapticService.heavyImpact();
    _scaleController.forward().then((_) => _scaleController.reverse());

    setState(() {
      _isEmergency = true;
      _locationFetching = true;
      _statusMessage = 'Getting your location...';
    });

    try {
      // Get current location
      final position = await _getCurrentLocation();
      
      setState(() {
        _statusMessage = 'Routing to nearest police station...';
      });

      // Route SOS to nearest police station
      final result = await PoliceStationService.routeSOSAlert(
        touristId: widget.touristId,
        touristName: widget.touristName,
        latitude: position.latitude,
        longitude: position.longitude,
        emergencyType: selectedEmergencyType,
        additionalInfo: _additionalInfoController.text.isNotEmpty 
            ? _additionalInfoController.text 
            : null,
      );

      if (result['success']) {
        _showSuccessDialog(result);
      } else {
        _showErrorDialog(result['message']);
      }

    } catch (e) {
      _showErrorDialog('Failed to send SOS alert: $e');
    }

    setState(() {
      _locationFetching = false;
    });
  }

  Future<Position> _getCurrentLocation() async {
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled');
    }

    // Check location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    // Get current position
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  void _showSuccessDialog(Map<String, dynamic> result) {
    final station = result['nearestStation'];
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Text('SOS Alert Sent!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your emergency alert has been routed to:', 
                 style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            _buildInfoRow('Police Station', station['name']),
            _buildInfoRow('Officer in Charge', station['officerInCharge']),
            _buildInfoRow('Distance', '${station['distanceKm']?.toStringAsFixed(1)} km'),
            _buildInfoRow('ETA', '${station['estimatedResponseTimeMinutes']} minutes'),
            _buildInfoRow('Contact', station['contactNumber']),
            _buildInfoRow('Alert ID', result['alertId']),
            
            if (station['outsideJurisdiction'] == true) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Outside normal jurisdiction - backup station assigned',
                        style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What happens next:', 
                       style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('• Police response team dispatched'),
                  Text('• Officer will contact you directly'),
                  Text('• Keep your phone accessible'),
                  Text('• Stay in a safe location if possible'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isEmergency = false;
                _statusMessage = 'Emergency alert sent successfully';
              });
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:', style: TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('SOS Alert Failed'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isEmergency = false;
                _statusMessage = 'Press and hold for emergency';
              });
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Emergency SOS'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.red.shade700, Colors.red.shade400, Colors.white],
            stops: [0.0, 0.3, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                // Emergency Type Selection
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emergency Type',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: selectedEmergencyType,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.emergency),
                          ),
                          items: emergencyTypes.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedEmergencyType = value!;
                            });
                          },
                        ),
                        SizedBox(height: 12),
                        TextField(
                          controller: _additionalInfoController,
                          decoration: InputDecoration(
                            labelText: 'Additional Information (Optional)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.info),
                            hintText: 'Describe your emergency...',
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                ),
                
                Spacer(),
                
                // SOS Button
                Center(
                  child: Column(
                    children: [
                      Text(
                        _statusMessage,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 30),
                      
                      GestureDetector(
                        onLongPress: _locationFetching ? null : _handleSOSPress,
                        child: AnimatedBuilder(
                          animation: _scaleAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _scaleAnimation.value,
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.red.shade600,
                                      Colors.red.shade800,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.red.withOpacity(0.5),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: AnimatedBuilder(
                                  animation: _pulseAnimation,
                                  builder: (context, child) {
                                    return CustomPaint(
                                      painter: PulsePainter(_pulseAnimation.value),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            if (_locationFetching)
                                              CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 3,
                                              )
                                            else
                                              Icon(
                                                Icons.emergency,
                                                size: 60,
                                                color: Colors.white,
                                              ),
                                            SizedBox(height: 8),
                                            Text(
                                              _locationFetching ? 'SENDING...' : 'SOS',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 24,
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
                            );
                          },
                        ),
                      ),
                      
                      SizedBox(height: 20),
                      Text(
                        'Hold to send emergency alert\nto nearest police station',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                
                Spacer(),
                
                // Info Card
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'How it works',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          '1. Your location is automatically detected\n'
                          '2. Alert is routed to nearest police station\n'
                          '3. Response team is dispatched immediately\n'
                          '4. Officer will contact you directly',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PulsePainter extends CustomPainter {
  final double animationValue;

  PulsePainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < 3; i++) {
      final circle = Paint()
        ..color = Colors.red.withOpacity(0.3 * (1 - animationValue))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      final radius = 100 + (20 * i * animationValue);
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        radius,
        circle,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}