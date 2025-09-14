import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/pure_auth_service.dart';
import 'screens/auth/login_screen.dart';

void main() {
  runApp(PureSmartTouristApp());
}

class PureSmartTouristApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => EmergencyProvider()),
        ChangeNotifierProvider(create: (_) => TouristProvider()),
      ],
      child: MaterialApp(
        title: 'Smart Tourist Safety',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: AuthWrapper(),
        routes: {
          '/home': (context) => SmartTouristHomePage(),
          '/login': (context) => LoginScreen(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        if (auth.isLoggedIn) {
          return SmartTouristHomePage();
        }
        return LoginScreen();
      },
    );
  }
}

class EmergencyProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _emergencies = [];
  bool _isEmergencyActive = false;

  List<Map<String, dynamic>> get emergencies => _emergencies;
  bool get isEmergencyActive => _isEmergencyActive;

  void triggerEmergency(String type, String description) {
    final emergency = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'type': type,
      'description': description,
      'timestamp': DateTime.now(),
      'status': 'Active',
      'location': 'Current Location',
    };
    _emergencies.insert(0, emergency);
    _isEmergencyActive = true;
    notifyListeners();
  }

  void resolveEmergency(String id) {
    _emergencies = _emergencies.map((e) {
      if (e['id'] == id) {
        e['status'] = 'Resolved';
      }
      return e;
    }).toList();
    _isEmergencyActive = false;
    notifyListeners();
  }
}

class TouristProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _incidents = [];
  List<Map<String, dynamic>> _safetyAlerts = [];

  List<Map<String, dynamic>> get incidents => _incidents;
  List<Map<String, dynamic>> get safetyAlerts => _safetyAlerts;

  void reportIncident(Map<String, dynamic> incident) {
    incident['id'] = DateTime.now().millisecondsSinceEpoch.toString();
    incident['timestamp'] = DateTime.now();
    incident['status'] = 'Reported';
    _incidents.insert(0, incident);
    notifyListeners();
  }

  void addSafetyAlert(String title, String description, String severity) {
    final alert = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': title,
      'description': description,
      'severity': severity,
      'timestamp': DateTime.now(),
    };
    _safetyAlerts.insert(0, alert);
    notifyListeners();
  }
}

class SmartTouristHomePage extends StatefulWidget {
  @override
  _SmartTouristHomePageState createState() => _SmartTouristHomePageState();
}

class _SmartTouristHomePageState extends State<SmartTouristHomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    DashboardPage(),
    EFIRPage(),
    SOSPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Tourist Safety'),
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.notifications),
            onPressed: () => _showNotifications(context),
          ),
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.blue,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report),
            label: 'E-FIR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emergency),
            label: 'SOS',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Safety Notifications'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.warning, color: Colors.orange),
              title: Text('Weather Alert'),
              subtitle: Text('Heavy rain expected in your area'),
            ),
            ListTile(
              leading: Icon(Icons.info, color: Colors.blue),
              title: Text('Tourist Advisory'),
              subtitle: Text('New safety protocols in effect'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        final user = auth.currentUserData!;
        return SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(user),
              SizedBox(height: 20),
              _buildSafetyScoreCard(user['safetyScore'] ?? 100),
              SizedBox(height: 20),
              _buildQuickActions(context),
              SizedBox(height: 20),
              _buildRecentActivity(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeCard(Map<String, dynamic> user) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.blue,
              child: Text(
                user['name'].toString().substring(0, 1),
                style: TextStyle(fontSize: 24, color: Colors.white),
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${user['name']}!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text('Location: ${user['location']}'),
                  Text('Status: Safe'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyScoreCard(int score) {
    Color scoreColor = score >= 80
        ? Colors.green
        : score >= 60
            ? Colors.orange
            : Colors.red;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Safety Score',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 8,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
            ),
            SizedBox(height: 10),
            Text(
              '$score/100',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: scoreColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildActionButton(
                  icon: Icons.report,
                  label: 'Report Incident',
                  color: Colors.orange,
                  onTap: () => _reportIncident(context),
                ),
                _buildActionButton(
                  icon: Icons.emergency,
                  label: 'Emergency SOS',
                  color: Colors.red,
                  onTap: () => _triggerSOS(context),
                ),
                _buildActionButton(
                  icon: Icons.location_on,
                  label: 'Share Location',
                  color: Colors.blue,
                  onTap: () => _shareLocation(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Activity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: Text('Safety Check Completed'),
              subtitle: Text('2 hours ago'),
            ),
            ListTile(
              leading: Icon(Icons.location_on, color: Colors.blue),
              title: Text('Location Updated'),
              subtitle: Text('5 hours ago'),
            ),
            ListTile(
              leading: Icon(Icons.report, color: Colors.orange),
              title: Text('Incident Reported'),
              subtitle: Text('1 day ago'),
            ),
          ],
        ),
      ),
    );
  }

  void _reportIncident(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Report Incident'),
        content: Text('Incident reporting feature will be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _triggerSOS(BuildContext context) {
    context.read<EmergencyProvider>().triggerEmergency(
          'SOS',
          'Emergency assistance requested',
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('SOS Alert Triggered! Help is on the way.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _shareLocation(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Location shared with emergency contacts')),
    );
  }
}

class EFIRPage extends StatefulWidget {
  @override
  _EFIRPageState createState() => _EFIRPageState();
}

class _EFIRPageState extends State<EFIRPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'Theft';

  final List<String> _incidentTypes = [
    'Theft',
    'Harassment',
    'Fraud',
    'Assault',
    'Lost Property',
    'Medical Emergency',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Electronic FIR (E-FIR)',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          Expanded(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedType,
                    decoration: InputDecoration(
                      labelText: 'Incident Type',
                      border: OutlineInputBorder(),
                    ),
                    items: _incidentTypes.map((type) {
                      return DropdownMenuItem(value: type, child: Text(type));
                    }).toList(),
                    onChanged: (value) => setState(() => _selectedType = value!),
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Incident Title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Please enter a title' : null,
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: 'Detailed Description',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value?.isEmpty ?? true
                        ? 'Please enter a description'
                        : null,
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _submitReport,
                    child: Text('Submit E-FIR'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 50),
                    ),
                  ),
                  SizedBox(height: 20),
                  Expanded(child: _buildReportsList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    return Consumer<TouristProvider>(
      builder: (context, provider, _) {
        if (provider.incidents.isEmpty) {
          return Center(
            child: Text('No incidents reported yet'),
          );
        }
        return ListView.builder(
          itemCount: provider.incidents.length,
          itemBuilder: (context, index) {
            final incident = provider.incidents[index];
            return Card(
              child: ListTile(
                leading: Icon(Icons.report, color: Colors.orange),
                title: Text(incident['title']),
                subtitle: Text(
                  '${incident['type']} - ${incident['status']}\n${incident['timestamp'].toString().substring(0, 16)}',
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }

  void _submitReport() {
    if (_formKey.currentState!.validate()) {
      final incident = {
        'type': _selectedType,
        'title': _titleController.text,
        'description': _descriptionController.text,
      };

      context.read<TouristProvider>().reportIncident(incident);

      _titleController.clear();
      _descriptionController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('E-FIR submitted successfully')),
      );
    }
  }
}

class SOSPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<EmergencyProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'Emergency SOS',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 40),
              Container(
                width: 200,
                height: 200,
                child: ElevatedButton(
                  onPressed: () => _triggerEmergency(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: CircleBorder(),
                    elevation: 10,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.emergency, size: 60, color: Colors.white),
                      SizedBox(height: 10),
                      Text(
                        'SOS',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 30),
              Text(
                'Press and hold for 3 seconds to trigger emergency alert',
                style: TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 30),
              if (provider.isEmergencyActive)
                Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Icon(Icons.warning, color: Colors.red, size: 40),
                        Text(
                          'EMERGENCY ACTIVE',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        Text('Help is on the way'),
                      ],
                    ),
                  ),
                ),
              SizedBox(height: 20),
              Expanded(child: _buildEmergencyHistory(provider)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmergencyHistory(EmergencyProvider provider) {
    if (provider.emergencies.isEmpty) {
      return Center(child: Text('No emergency alerts'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Emergency History',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 10),
        Expanded(
          child: ListView.builder(
            itemCount: provider.emergencies.length,
            itemBuilder: (context, index) {
              final emergency = provider.emergencies[index];
              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.emergency,
                    color: emergency['status'] == 'Active'
                        ? Colors.red
                        : Colors.grey,
                  ),
                  title: Text(emergency['type']),
                  subtitle: Text(
                    '${emergency['description']}\n${emergency['timestamp'].toString().substring(0, 16)}',
                  ),
                  trailing: Text(emergency['status']),
                  isThreeLine: true,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _triggerEmergency(BuildContext context) {
    context.read<EmergencyProvider>().triggerEmergency(
          'Emergency SOS',
          'Tourist emergency assistance required immediately',
        );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.emergency, color: Colors.red),
            SizedBox(width: 10),
            Text('Emergency Alert Sent'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Your emergency alert has been sent to:'),
            SizedBox(height: 10),
            Text('• Local authorities'),
            Text('• Emergency contacts'),
            Text('• Tourist safety center'),
            SizedBox(height: 10),
            Text('Help is on the way!'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        final user = auth.currentUserData!;
        return Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.blue,
                child: Text(
                  user['name'].toString().substring(0, 2).toUpperCase(),
                  style: TextStyle(fontSize: 36, color: Colors.white),
                ),
              ),
              SizedBox(height: 20),
              Text(
                user['name'],
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(user['email']),
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ID: ${user['id']}',
                  style: TextStyle(
                    color: Colors.blue.shade800,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              SizedBox(height: 30),
              _buildProfileOption(
                icon: Icons.security,
                title: 'Safety Score',
                subtitle: '${user['safetyScore']}/100',
              ),
              _buildProfileOption(
                icon: Icons.location_on,
                title: 'Current Location',
                subtitle: user['location'] ?? 'Unknown',
              ),
              _buildProfileOption(
                icon: Icons.phone,
                title: 'Phone Number',
                subtitle: user['phone'] ?? 'Not provided',
              ),
              if (user['emergencyContact'] != null)
                _buildProfileOption(
                  icon: Icons.emergency_share,
                  title: 'Emergency Contact',
                  subtitle: user['emergencyContact'],
                ),
              _buildProfileOption(
                icon: Icons.verified,
                title: 'Verification Status',
                subtitle: user['verificationStatus'] ?? 'pending',
              ),
              _buildProfileOption(
                icon: Icons.settings,
                title: 'Settings',
                subtitle: 'App preferences',
              ),
              SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => auth.signOut(),
                child: Text('Logout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  minimumSize: Size(double.infinity, 50),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.blue),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.chevron_right),
        onTap: () {
          // Navigate to respective settings page
        },
      ),
    );
  }
}
