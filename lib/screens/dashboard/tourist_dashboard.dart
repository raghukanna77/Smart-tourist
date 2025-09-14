import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../widgets/safety_score_widget.dart';
import '../../widgets/ai_assistant_widget.dart';
import '../../widgets/location_tracking_widget.dart';
import '../../widgets/digital_id_widget.dart';
import '../../widgets/emergency_sos_widget_fixed.dart';
import '../../widgets/enhanced_sos_widget.dart';
import '../../services/ai_service.dart';
import '../../services/haptic_service.dart';
import '../efir/efir_form_screen.dart';
import '../chatbot_screen.dart';
import '../../services/location_tracking_service.dart';
import '../../services/mongodb_service.dart';
import '../../services/mock_mongodb_service.dart';
import '../../models/safety_metrics.dart';

class TouristDashboard extends StatefulWidget {
  const TouristDashboard({Key? key}) : super(key: key);

  @override
  State<TouristDashboard> createState() => _TouristDashboardState();
}

class _TouristDashboardState extends State<TouristDashboard>
    with TickerProviderStateMixin {
  late AnimationController _headerController;
  late AnimationController _pulseController;
  late AnimationController _particleController;
  
  final AIService _aiService = AIService();
  final HapticService _hapticService = HapticService();
  
  SafetyMetrics? _currentMetrics;
  List<AIInsight> _aiInsights = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadDashboardData();
    _initializeLocationTracking();
  }

  void _initializeLocationTracking() async {
    try {
      if (kIsWeb) {
        // Mock location tracking for web
        print('🌐 Web mode: Mock location tracking initialized');
        return;
      }
      
      // Real location tracking for mobile/desktop
      await MongoDBService.connect();
      
      // Start location tracking for the current tourist
      final digitalId = 'ST12345'; // Get from current user session
      final deviceId = 'DEV001'; // Get from device info
      
      final started = await LocationTrackingService.instance.startTracking(digitalId, deviceId);
      if (started) {
        print('Location tracking started successfully');
      } else {
        print('Failed to start location tracking');
      }
    } catch (e) {
      print('Error initializing location tracking: $e');
    }
  }

  void _initializeAnimations() {
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
    
    _particleController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _headerController.forward();
  }

  Future<void> _loadDashboardData() async {
    try {
      await Future.delayed(Duration(milliseconds: 500));
      
      final metrics = await _aiService.calculateSafetyMetrics();
      final insights = await _aiService.generateInsights();
      
      setState(() {
        _currentMetrics = metrics;
        _aiInsights = insights;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _headerController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    
    // Stop location tracking
    LocationTrackingService.instance.stopTracking();
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
              Color(0xFF6B73FF),
              Color(0xFF000DFF),
            ],
            stops: [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAnimatedHeader(),
              SliverToBoxAdapter(
                child: AnimationLimiter(
                  child: Column(
                    children: AnimationConfiguration.toStaggeredList(
                      duration: const Duration(milliseconds: 500),
                      childAnimationBuilder: (widget) => SlideAnimation(
                        horizontalOffset: 50.0,
                        child: FadeInAnimation(child: widget),
                      ),
                      children: [
                        _buildSafetyScoreSection(),
                        _buildQuickActionsGrid(),
                        _buildAIInsightsSection(),
                        _buildDigitalIDSection(),
                        _buildLocationSection(),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildEmergencyFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildAnimatedHeader() {
    return SliverAppBar(
      expandedHeight: 280,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          children: [
            // Particle Background
            AnimatedBuilder(
              animation: _particleController,
              builder: (context, child) {
                return CustomPaint(
                  painter: ParticlePainter(_particleController.value),
                  size: Size.infinite,
                );
              },
            ),
            
            // Glassmorphic Header
            Positioned.fill(
              child: GlassmorphicContainer(
                width: double.infinity,
                height: 280,
                borderRadius: 0,
                blur: 20,
                alignment: Alignment.bottomCenter,
                border: 0,
                linearGradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.05),
                  ],
                ),
                borderGradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.2),
                    Colors.white.withOpacity(0.1),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.security,
                              color: Colors.white,
                              size: 32,
                            ),
                          ).animate().scale(
                            delay: 200.ms,
                            duration: 600.ms,
                            curve: Curves.elasticOut,
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Smart Tourist Safety',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Poppins',
                                  ),
                                ).animate().fadeIn(
                                  delay: 400.ms,
                                  duration: 800.ms,
                                ).slideX(begin: -0.3),
                                Text(
                                  'AI-Powered Protection',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                    fontFamily: 'Inter',
                                  ),
                                ).animate().fadeIn(
                                  delay: 600.ms,
                                  duration: 800.ms,
                                ).slideX(begin: -0.3),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _showProfile(),
                            icon: Icon(
                              Icons.account_circle,
                              color: Colors.white,
                              size: 28,
                            ),
                          ).animate().fadeIn(delay: 700.ms),
                          IconButton(
                            onPressed: () => _hapticService.lightImpact(),
                            icon: Icon(
                              Icons.notifications,
                              color: Colors.white,
                              size: 28,
                            ),
                          ).animate().fadeIn(delay: 800.ms),
                        ],
                      ),
                      SizedBox(height: 20),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Marina Beach, Chennai',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontFamily: 'Inter',
                              ),
                            ),
                            Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'SAFE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 1000.ms).slideY(begin: 0.3),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyScoreSection() {
    return Container(
      margin: EdgeInsets.all(16),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: 200,
        borderRadius: 24,
        blur: 20,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05),
          ],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
        ),
        child: _isLoading
            ? _buildLoadingShimmer()
            : SafetyScoreWidget(metrics: _currentMetrics!),
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    final actions = [
      ActionItem(
        icon: Icons.emergency,
        title: 'Emergency SOS',
        color: Colors.red,
        onTap: () => _showEmergencyDialog(),
      ),
      ActionItem(
        icon: Icons.report_problem,
        title: 'File E-FIR',
        color: Colors.orange,
        onTap: () => _navigateToEFIR(),
      ),
      ActionItem(
        icon: Icons.location_on,
        title: 'Track Location',
        color: Colors.blue,
        onTap: () => _showLocationTracking(),
      ),
      ActionItem(
        icon: Icons.chat,
        title: 'Chatbot',
        color: Colors.purple,
        onTap: () => _openChatbot(),
      ),
      ActionItem(
        icon: Icons.qr_code,
        title: 'Digital ID',
        color: Colors.green,
        onTap: () => _showDigitalID(),
      ),
    ];

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.1,
        ),
        itemCount: actions.length,
        itemBuilder: (context, index) {
          final action = actions[index];
          return GestureDetector(
            onTap: () {
              _hapticService.mediumImpact();
              action.onTap();
            },
            child: GlassmorphicContainer(
              width: double.infinity,
              height: double.infinity,
              borderRadius: 20,
              blur: 15,
              alignment: Alignment.center,
              border: 1,
              linearGradient: LinearGradient(
                colors: [
                  action.color.withOpacity(0.1),
                  action.color.withOpacity(0.05),
                ],
              ),
              borderGradient: LinearGradient(
                colors: [
                  action.color.withOpacity(0.3),
                  action.color.withOpacity(0.1),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: action.color.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      action.icon,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    action.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ).animate().scale(
            delay: Duration(milliseconds: 200 * index),
            duration: 600.ms,
            curve: Curves.elasticOut,
          );
        },
      ),
    );
  }

  Widget _buildAIInsightsSection() {
    return Container(
      margin: EdgeInsets.all(16),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: 150,
        borderRadius: 24,
        blur: 20,
        alignment: Alignment.centerLeft,
        border: 2,
        linearGradient: LinearGradient(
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
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 24,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'AI Security Insights',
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
                      color: Colors.green.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '98% Confidence',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              if (_aiInsights.isNotEmpty)
                Text(
                  _aiInsights.first.message,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontFamily: 'Inter',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                )
              else
                Shimmer.fromColors(
                  baseColor: Colors.white24,
                  highlightColor: Colors.white38,
                  child: Container(
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDigitalIDSection() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      child: DigitalIDWidget(),
    );
  }

  Widget _buildLocationSection() {
    return Container(
      margin: EdgeInsets.all(16),
      child: LocationTrackingWidget(),
    );
  }

  Widget _buildEmergencyFAB() {
    return Container(
      width: 80,
      height: 80,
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
      child: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        onPressed: () {
          _hapticService.heavyImpact();
          _showEmergencyDialog();
        },
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.0 + (_pulseController.value * 0.1),
              child: Icon(
                Icons.emergency,
                color: Colors.white,
                size: 36,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.white24,
      highlightColor: Colors.white38,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(height: 16),
          Container(
            width: 150,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  void _showEmergencyDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnhancedSOSWidget(
          touristId: 'ST12345', // In real app, get from user session
          touristName: 'Current User', // In real app, get from user session
        ),
      ),
    );
  }

  void _showLocationTracking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationTrackingWidget(),
      ),
    );
  }

  void _showAIAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIAssistantWidget(),
    );
  }

  void _openChatbot() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatbotScreen(),
      ),
    );
  }

  void _showDigitalID() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DigitalIDWidget(),
      ),
    );
  }

  void _navigateToEFIR() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EFIRFormScreen(),
      ),
    );
  }

  void _showProfile() {
    _hapticService.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildProfileSheet(),
    );
  }

  Widget _buildProfileSheet() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            
            SizedBox(height: 24),
            
            // Profile Header
            Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade400, Colors.purple.shade400],
                    ),
                  ),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tourist User',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Smart Tourist ID: ST12345',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(top: 8),
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.withOpacity(0.5)),
                        ),
                        child: Text(
                          'Verified User',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 32),
            
            // Profile Options
            Expanded(
              child: ListView(
                children: [
                  _buildProfileOption(
                    Icons.person_outline,
                    'Edit Profile',
                    'Update your personal information',
                    () => _showEditProfile(),
                  ),
                  _buildProfileOption(
                    Icons.security,
                    'Security Settings',
                    'Manage privacy and security',
                    () => _showSecuritySettings(),
                  ),
                  _buildProfileOption(
                    Icons.contact_emergency,
                    'Emergency Contacts',
                    'Manage emergency contact list',
                    () => _showEmergencyContacts(),
                  ),
                  _buildProfileOption(
                    Icons.location_history,
                    'Location History',
                    'View your travel history',
                    () => _showLocationHistory(),
                  ),
                  _buildProfileOption(
                    Icons.settings,
                    'App Settings',
                    'Configure app preferences',
                    () => _showAppSettings(),
                  ),
                  _buildProfileOption(
                    Icons.help_outline,
                    'Help & Support',
                    'Get help and contact support',
                    () => _showHelp(),
                  ),
                  SizedBox(height: 16),
                  _buildProfileOption(
                    Icons.logout,
                    'Sign Out',
                    'Sign out of your account',
                    () => _signOut(),
                    isDestructive: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileOption(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isDestructive 
                ? Colors.red.withOpacity(0.1)
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDestructive 
                  ? Colors.red.withOpacity(0.3)
                  : Colors.white.withOpacity(0.2),
            ),
          ),
          child: Icon(
            icon,
            color: isDestructive ? Colors.red : Colors.white,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDestructive ? Colors.red : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.white60,
            fontSize: 14,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: Colors.white.withOpacity(0.5),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Colors.transparent,
      ),
    );
  }

  // Profile option handlers
  void _showEditProfile() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Edit Profile - Coming Soon!')),
    );
  }

  void _showSecuritySettings() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Security Settings - Coming Soon!')),
    );
  }

  void _showEmergencyContacts() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Emergency Contacts - Coming Soon!')),
    );
  }

  void _showLocationHistory() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Location History - Coming Soon!')),
    );
  }

  void _showAppSettings() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('App Settings - Coming Soon!')),
    );
  }

  void _showHelp() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Help & Support - Coming Soon!')),
    );
  }

  void _signOut() {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sign Out'),
        content: Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class ActionItem {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  ActionItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });
}

class ParticlePainter extends CustomPainter {
  final double animationValue;

  ParticlePainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 20; i++) {
      final x = (i * 50.0 + animationValue * 100) % size.width;
      final y = (i * 30.0 + animationValue * 50) % size.height;
      canvas.drawCircle(Offset(x, y), 2.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
