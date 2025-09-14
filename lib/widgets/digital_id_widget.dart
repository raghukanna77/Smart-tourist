import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import '../services/blockchain_service.dart';
import '../services/haptic_service.dart';
import '../services/pure_auth_service.dart';
import '../models/digital_identity.dart';
import '../models/verification_record.dart';

class DigitalIDWidget extends StatefulWidget {
  const DigitalIDWidget({Key? key}) : super(key: key);

  @override
  State<DigitalIDWidget> createState() => _DigitalIDWidgetState();
}

class _DigitalIDWidgetState extends State<DigitalIDWidget>
    with TickerProviderStateMixin {
  late AnimationController _hologramController;
  late AnimationController _verificationController;
  late AnimationController _blockchainController;
  late Animation<double> _hologramAnimation;
  late Animation<double> _verificationAnimation;
  
  final BlockchainService _blockchainService = BlockchainService();
  final HapticService _hapticService = HapticService();
  final PureAuthService _authService = PureAuthService();

  DigitalIdentity? _digitalIdentity;
  String? _qrData;
  List<VerificationRecord> _verificationHistory = [];
  bool _isVerifying = false;
  bool _isOnBlockchain = false;
  String? _blockchainHash;
  double _trustScore = 0.0;

  // Holographic effect colors
  final List<Color> _hologramColors = [
    Colors.cyan,
    Colors.purple,
    Colors.pink,
    Colors.blue,
    Colors.green,
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadDigitalIdentity();
  }

  void _initializeAnimations() {
    _hologramController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    _verificationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _blockchainController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _hologramAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _hologramController,
      curve: Curves.linear,
    ));

    _verificationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _verificationController,
      curve: Curves.elasticOut,
    ));

    _hologramController.repeat();
  }

  Future<void> _loadDigitalIdentity() async {
    final userData = await _authService.getCurrentUser();
    if (userData != null) {
      _digitalIdentity = DigitalIdentity(
        id: userData['userId'],
        name: userData['name'] ?? 'Tourist User',
        email: userData['email'] ?? '',
        phone: userData['phone'] ?? '',
        nationality: userData['nationality'] ?? 'Unknown',
        dateOfBirth: userData['dateOfBirth'] ?? '',
        passportNumber: userData['passportNumber'] ?? '',
        emergencyContact: userData['emergencyContact'] ?? '',
        createdAt: DateTime.parse(userData['createdAt']),
        verificationLevel: VerificationLevel.verified,
        biometricHash: _generateBiometricHash(),
      );

      _generateQRCode();
      _calculateTrustScore();
      _checkBlockchainStatus();
      
      setState(() {});
    }
  }

  String _generateBiometricHash() {
    // Simulate biometric data hash
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final deviceInfo = 'device_fingerprint_simulation';
    final combined = '${_digitalIdentity?.id}$timestamp$deviceInfo';
    
    return sha256.convert(utf8.encode(combined)).toString().substring(0, 16);
  }

  void _generateQRCode() {
    if (_digitalIdentity == null) return;

    final qrContent = {
      'type': 'smart_tourist_digital_id',
      'version': '1.0',
      'id': _digitalIdentity!.id,
      'name': _digitalIdentity!.name,
      'verification_level': _digitalIdentity!.verificationLevel.toString(),
      'trust_score': _trustScore,
      'blockchain_hash': _blockchainHash,
      'timestamp': DateTime.now().toIso8601String(),
      'biometric_hash': _digitalIdentity!.biometricHash,
    };

    setState(() {
      _qrData = jsonEncode(qrContent);
    });
  }

  void _calculateTrustScore() {
    if (_digitalIdentity == null) return;

    double score = 50.0; // Base score

    // Verification level bonus
    switch (_digitalIdentity!.verificationLevel) {
      case VerificationLevel.basic:
        score += 10.0;
        break;
      case VerificationLevel.verified:
        score += 25.0;
        break;
      case VerificationLevel.premium:
        score += 40.0;
        break;
    }

    // Account age bonus
    final daysSinceCreation = DateTime.now().difference(_digitalIdentity!.createdAt).inDays;
    if (daysSinceCreation > 365) {
      score += 15.0;
    } else if (daysSinceCreation > 90) {
      score += 10.0;
    } else if (daysSinceCreation > 30) {
      score += 5.0;
    }

    // Verification history bonus
    score += _verificationHistory.length * 2.0;

    // Blockchain registration bonus
    if (_isOnBlockchain) {
      score += 20.0;
    }

    setState(() {
      _trustScore = math.max(0, math.min(100, score));
    });
  }

  Future<void> _checkBlockchainStatus() async {
    if (_digitalIdentity == null) return;

    try {
      final isRegistered = await _blockchainService.isIdentityRegistered(_digitalIdentity!.id);
      if (isRegistered) {
        final hash = await _blockchainService.getIdentityHash(_digitalIdentity!.id);
        setState(() {
          _isOnBlockchain = true;
          _blockchainHash = hash;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  @override
  void dispose() {
    _hologramController.dispose();
    _verificationController.dispose();
    _blockchainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: double.infinity,
      borderRadius: 20,
      blur: 20,
      alignment: Alignment.topCenter,
      border: 2,
      linearGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.indigo.withOpacity(0.1),
          Colors.purple.withOpacity(0.05),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [
          Colors.indigo.withOpacity(0.3),
          Colors.purple.withOpacity(0.2),
        ],
      ),
      child: _digitalIdentity == null
          ? _buildLoadingState()
          : _buildDigitalIDCard(),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.indigo),
          SizedBox(height: 16),
          Text(
            'Loading Digital Identity...',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDigitalIDCard() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          _buildCardHeader(),
          SizedBox(height: 24),
          _buildHolographicCard(),
          SizedBox(height: 24),
          _buildVerificationSection(),
          SizedBox(height: 24),
          _buildBlockchainSection(),
          SizedBox(height: 24),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildCardHeader() {
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Colors.indigo.shade400,
                Colors.purple.shade400,
              ],
            ),
          ),
          child: Icon(
            Icons.badge,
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
                'Digital Tourist ID',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
              Text(
                'Blockchain Verified Identity',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
        
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getTrustScoreColor().withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _getTrustScoreColor().withOpacity(0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified,
                color: _getTrustScoreColor(),
                size: 16,
              ),
              SizedBox(width: 4),
              Text(
                '${_trustScore.toInt()}%',
                style: TextStyle(
                  color: _getTrustScoreColor(),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHolographicCard() {
    return AnimatedBuilder(
      animation: _hologramAnimation,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          height: 280,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _getHologramGradient(),
              stops: [
                (_hologramAnimation.value - 0.2).clamp(0.0, 1.0),
                (_hologramAnimation.value).clamp(0.0, 1.0),
                (_hologramAnimation.value + 0.2).clamp(0.0, 1.0),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: _hologramColors[(_hologramAnimation.value * _hologramColors.length).floor() % _hologramColors.length]
                    .withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DIGITAL IDENTITY',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            _digitalIdentity!.name.toUpperCase(),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                      
                      if (_qrData != null)
                        Container(
                          width: 80,
                          height: 80,
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: QrImageView(
                            data: _qrData!,
                            version: QrVersions.auto,
                            size: 64,
                          ),
                        ),
                    ],
                  ),
                  
                  SizedBox(height: 24),
                  
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCardField('ID NUMBER', _digitalIdentity!.id),
                            SizedBox(height: 12),
                            _buildCardField('NATIONALITY', _digitalIdentity!.nationality),
                          ],
                        ),
                      ),
                      SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCardField('TRUST SCORE', '${_trustScore.toInt()}%'),
                            SizedBox(height: 12),
                            _buildCardField('STATUS', _getVerificationStatus()),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  Spacer(),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BIOMETRIC HASH',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _digitalIdentity!.biometricHash,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      
                      if (_isOnBlockchain)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.link, color: Colors.green, size: 12),
                              SizedBox(width: 4),
                              Text(
                                'BLOCKCHAIN',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user, color: Colors.blue, size: 24),
              SizedBox(width: 12),
              Text(
                'Verification Status',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: _buildVerificationItem(
                  'Identity',
                  _digitalIdentity!.verificationLevel != VerificationLevel.basic,
                  Icons.person,
                ),
              ),
              Expanded(
                child: _buildVerificationItem(
                  'Documents',
                  _digitalIdentity!.passportNumber.isNotEmpty,
                  Icons.description,
                ),
              ),
              Expanded(
                child: _buildVerificationItem(
                  'Biometric',
                  _digitalIdentity!.biometricHash.isNotEmpty,
                  Icons.fingerprint,
                ),
              ),
            ],
          ),
          
          if (_verificationHistory.isNotEmpty) ...[
            SizedBox(height: 16),
            Text(
              'Recent Verifications',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            ...(_verificationHistory.take(3).map((record) => 
              _buildVerificationRecord(record)
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildVerificationItem(String label, bool isVerified, IconData icon) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isVerified 
                ? Colors.green.withOpacity(0.2)
                : Colors.grey.withOpacity(0.2),
            border: Border.all(
              color: isVerified 
                  ? Colors.green.withOpacity(0.5)
                  : Colors.grey.withOpacity(0.5),
            ),
          ),
          child: Icon(
            isVerified ? Icons.check : icon,
            color: isVerified ? Colors.green : Colors.grey,
            size: 24,
          ),
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationRecord(VerificationRecord record) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            record.isSuccessful ? Icons.check_circle : Icons.error,
            color: record.isSuccessful ? Colors.green : Colors.red,
            size: 16,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              record.verifierName,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontFamily: 'Inter',
              ),
            ),
          ),
          Text(
            _formatDate(record.timestamp),
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockchainSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link, color: Colors.purple, size: 24),
              SizedBox(width: 12),
              Text(
                'Blockchain Registration',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
              Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _isOnBlockchain 
                      ? Colors.green.withOpacity(0.2)
                      : Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isOnBlockchain 
                        ? Colors.green.withOpacity(0.5)
                        : Colors.orange.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  _isOnBlockchain ? 'REGISTERED' : 'PENDING',
                  style: TextStyle(
                    color: _isOnBlockchain ? Colors.green : Colors.orange,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          if (_isOnBlockchain) ...[
            Text(
              'Your identity is secured on the blockchain with tamper-proof verification.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontFamily: 'Inter',
              ),
            ),
            if (_blockchainHash != null) ...[
              SizedBox(height: 12),
              Text(
                'Hash: ${_blockchainHash!.substring(0, 20)}...',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ] else ...[
            Text(
              'Register your identity on the blockchain for enhanced security and global verification.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontFamily: 'Inter',
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _registerOnBlockchain,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Register on Blockchain',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _shareDigitalID,
                icon: Icon(Icons.share, color: Colors.white),
                label: Text('Share ID', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _verifyIdentity,
                icon: Icon(Icons.security, color: Colors.white),
                label: Text('Verify', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        
        SizedBox(height: 12),
        
        ElevatedButton.icon(
          onPressed: _downloadIDCard,
          icon: Icon(Icons.download, color: Colors.white),
          label: Text('Download ID Card', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            padding: EdgeInsets.symmetric(vertical: 16),
            minimumSize: Size(double.infinity, 0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  List<Color> _getHologramGradient() {
    final index = (_hologramAnimation.value * _hologramColors.length).floor() % _hologramColors.length;
    final nextIndex = (index + 1) % _hologramColors.length;
    
    return [
      _hologramColors[index].withOpacity(0.3),
      _hologramColors[nextIndex].withOpacity(0.2),
      _hologramColors[index].withOpacity(0.1),
    ];
  }

  Color _getTrustScoreColor() {
    if (_trustScore >= 80) return Colors.green;
    if (_trustScore >= 60) return Colors.orange;
    return Colors.red;
  }

  String _getVerificationStatus() {
    switch (_digitalIdentity!.verificationLevel) {
      case VerificationLevel.basic:
        return 'BASIC';
      case VerificationLevel.verified:
        return 'VERIFIED';
      case VerificationLevel.premium:
        return 'PREMIUM';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _shareDigitalID() async {
    if (_qrData == null) return;
    
    _hapticService.lightImpact();
    
    try {
      await Share.share(
        'My Smart Tourist Digital ID: $_qrData',
        subject: 'Smart Tourist Digital Identity',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share: $e')),
      );
    }
  }

  Future<void> _verifyIdentity() async {
    setState(() {
      _isVerifying = true;
    });
    
    _hapticService.mediumImpact();
    _verificationController.forward();
    
    // Simulate verification process
    await Future.delayed(Duration(seconds: 2));
    
    final newRecord = VerificationRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      verifierName: 'Smart Tourist System',
      timestamp: DateTime.now(),
      isSuccessful: true,
      verificationMethod: 'Digital Signature',
    );
    
    setState(() {
      _verificationHistory.insert(0, newRecord);
      _isVerifying = false;
    });
    
    _calculateTrustScore();
    _hapticService.successFeedback();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Identity verification successful!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _registerOnBlockchain() async {
    if (_digitalIdentity == null) return;
    
    _hapticService.mediumImpact();
    _blockchainController.forward();
    
    try {
      final hash = await _blockchainService.registerIdentity(_digitalIdentity!);
      
      setState(() {
        _isOnBlockchain = true;
        _blockchainHash = hash;
      });
      
      _calculateTrustScore();
      _generateQRCode();
      
      _hapticService.successFeedback();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully registered on blockchain!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _hapticService.errorFeedback();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Blockchain registration failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _downloadIDCard() async {
    _hapticService.lightImpact();
    
    // This would generate and save a PDF or image of the ID card
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('ID Card download started...'),
        backgroundColor: Colors.blue,
      ),
    );
  }
}
