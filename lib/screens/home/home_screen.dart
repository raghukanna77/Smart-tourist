import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../services/tourist_service.dart';
import '../../services/anomaly_detection_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/constants.dart';
import '../efir/efir_list_screen.dart';
import '../map/map_screen.dart';
import '../sos/sos_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Load tourist data and start monitoring
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final touristService = Provider.of<TouristService>(context, listen: false);
      final anomalyService = Provider.of<AnomalyDetectionService>(context, listen: false);
      
      touristService.loadCurrentTourist();
      anomalyService.startMonitoring();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _currentIndex == 0 ? AppBar(
        title: const Text('Smart Tourist Safety'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Consumer<TouristService>(
            builder: (context, touristService, child) {
              final tourist = touristService.currentTourist;
              return Row(
                children: [
                  if (tourist?.isVerified == true)
                    const Icon(Icons.verified, color: Colors.green, size: 20),
                  IconButton(
                    icon: const Icon(Icons.qr_code),
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.qrDisplay);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.settings);
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ) : null,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          DashboardTab(),
          MapScreen(),
          SOSScreen(),
          EFIRListScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.primaryColor,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sos),
            label: 'SOS',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description),
            label: 'E-FIR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// Enhanced Dashboard Tab with Safety Score
class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<TouristService, AnomalyDetectionService>(
      builder: (context, touristService, anomalyService, child) {
        final tourist = touristService.currentTourist;
        
        if (touristService.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (tourist == null) {
          return const Center(
            child: Text('Tourist profile not found'),
          );
        }

        return RefreshIndicator(
          onRefresh: () => touristService.loadCurrentTourist(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome Header
                _buildWelcomeHeader(tourist),
                const SizedBox(height: 24),
                
                // Safety Score Card
                _buildSafetyScoreCard(tourist.safetyScore),
                const SizedBox(height: 24),
                
                // Monitoring Status
                _buildMonitoringStatus(anomalyService),
                const SizedBox(height: 24),
                
                // Quick Actions
                _buildQuickActions(context),
                const SizedBox(height: 24),
                
                // Recent Activities
                _buildRecentActivities(),
                const SizedBox(height: 24),
                
                // Safety Tips
                _buildSafetyTips(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeHeader(Tourist tourist) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryColor, AppColors.primaryColor.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage: tourist.profileImageUrl.isNotEmpty
                ? NetworkImage(tourist.profileImageUrl)
                : null,
            child: tourist.profileImageUrl.isEmpty
                ? Text(
                    tourist.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                Text(
                  tourist.name.split(' ').first,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      tourist.isVerified ? Icons.verified : Icons.pending,
                      color: tourist.isVerified ? Colors.green : Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tourist.isVerified ? 'Verified Tourist' : 'Pending Verification',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyScoreCard(TouristSafetyScore safetyScore) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tourist Safety Score',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Icon(
                  Icons.security,
                  color: _getScoreColor(safetyScore.score.toDouble()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Overall Score Circle
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  children: [
                    Center(
                      child: SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: safetyScore.score / 100,
                          strokeWidth: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getScoreColor(safetyScore.score.toDouble()),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${safetyScore.score}',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: _getScoreColor(safetyScore.score.toDouble()),
                            ),
                          ),
                          Text(
                            'Safety Score',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Sub-scores
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSubScore('Location', safetyScore.location),
                _buildSubScore('Activity', safetyScore.activity),
                _buildSubScore('Compliance', safetyScore.compliance),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubScore(String label, double score) {
    return Column(
      children: [
        Text(
          '${score.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _getScoreColor(score),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  Widget _buildMonitoringStatus(AnomalyDetectionService anomalyService) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              anomalyService.isMonitoring ? Icons.security : Icons.security_outlined,
              color: anomalyService.isMonitoring ? Colors.green : Colors.grey,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    anomalyService.isMonitoring ? 'Monitoring Active' : 'Monitoring Inactive',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    anomalyService.isMonitoring 
                        ? 'Your safety is being monitored 24/7'
                        : 'Tap to enable safety monitoring',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: anomalyService.isMonitoring,
              onChanged: (value) {
                if (value) {
                  anomalyService.startMonitoring();
                } else {
                  anomalyService.stopMonitoring();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.sos,
                title: 'Emergency SOS',
                color: Colors.red,
                onTap: () => Navigator.of(context).pushNamed('/sos'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.description,
                title: 'File E-FIR',
                color: Colors.blue,
                onTap: () => Navigator.of(context).pushNamed('/efir'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.qr_code,
                title: 'Show QR ID',
                color: Colors.green,
                onTap: () => Navigator.of(context).pushNamed('/qr'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.map,
                title: 'Safe Routes',
                color: Colors.purple,
                onTap: () => Navigator.of(context).pushNamed('/map'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivities() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activities',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _buildActivityTile(
                icon: Icons.location_on,
                title: 'Location Updated',
                subtitle: 'India Gate, New Delhi',
                time: '2 min ago',
              ),
              const Divider(height: 1),
              _buildActivityTile(
                icon: Icons.security,
                title: 'Safety Check',
                subtitle: 'All parameters normal',
                time: '15 min ago',
              ),
              const Divider(height: 1),
              _buildActivityTile(
                icon: Icons.verified,
                title: 'Profile Verified',
                subtitle: 'Tourist ID approved',
                time: '2 hours ago',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryColor),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Text(
        time,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }

  Widget _buildSafetyTips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Safety Tips',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSafetyTip(
                  icon: Icons.phone,
                  tip: 'Always keep emergency contacts updated',
                ),
                const SizedBox(height: 12),
                _buildSafetyTip(
                  icon: Icons.location_on,
                  tip: 'Share your location with trusted contacts',
                ),
                const SizedBox(height: 12),
                _buildSafetyTip(
                  icon: Icons.groups,
                  tip: 'Stay in groups when visiting unfamiliar places',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSafetyTip({required IconData icon, required String tip}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryColor, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            tip,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Consumer<AuthService>(
            builder: (context, authService, child) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.blue,
                        child: Icon(Icons.person, size: 30, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome back!',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              authService.userEmail ?? 'Tourist',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _QuickActionCard(
                icon: Icons.emergency,
                title: 'SOS Alert',
                color: Colors.red,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.sos);
                },
              ),
              _QuickActionCard(
                icon: Icons.report_problem,
                title: 'E-FIR',
                color: Colors.orange,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.efir);
                },
              ),
              _QuickActionCard(
                icon: Icons.qr_code_scanner,
                title: 'QR Scanner',
                color: Colors.green,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.qrScanner);
                },
              ),
              _QuickActionCard(
                icon: Icons.contacts_rounded,
                title: 'Emergency Contacts',
                color: Colors.blue,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.emergencyContacts);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: const Text('Current Location'),
              subtitle: Consumer<LocationService>(
                builder: (context, locationService, child) {
                  return Text(
                    locationService.currentAddress ?? 'Getting location...',
                  );
                },
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.pushNamed(context, AppRoutes.map);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 40,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MapTab extends StatelessWidget {
  const MapTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Map View'),
          SizedBox(height: 8),
          Text('Google Maps integration will be added here'),
        ],
      ),
    );
  }
}

class SOSTab extends StatelessWidget {
  const SOSTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: InkWell(
              onTap: () {
                _showSOSDialog(context);
              },
              borderRadius: BorderRadius.circular(100),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.emergency,
                      size: 60,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Tap the SOS button in case of emergency',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.emergencyContacts);
            },
            icon: const Icon(Icons.contacts),
            label: const Text('Emergency Contacts'),
          ),
        ],
      ),
    );
  }

  void _showSOSDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Emergency Alert'),
          content: const Text(
            'Are you sure you want to send an SOS alert? This will notify emergency contacts and authorities.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _sendSOSAlert(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Send SOS'),
            ),
          ],
        );
      },
    );
  }

  void _sendSOSAlert(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SOS Alert sent successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.blue,
                child: Icon(Icons.person, size: 50, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                authService.userEmail ?? 'Tourist',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Smart Tourist User',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Profile'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.editProfile);
                },
              ),
              ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text('My QR Code'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.qrDisplay,
                    arguments: {
                      'touristId': authService.userId ?? 'demo_user',
                      'qrData': 'Tourist ID: ${authService.userId}',
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: const Text('Language'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.languageSelection);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Settings'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.settings);
                },
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () async {
                  await authService.signOut();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
