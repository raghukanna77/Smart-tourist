import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../services/mongodb_service.dart';
import '../../services/mock_mongodb_service.dart';

class EFIRFormScreen extends StatefulWidget {
  final String? reportType;
  final Map<String, dynamic>? initialData;

  const EFIRFormScreen({
    super.key,
    this.reportType,
    this.initialData,
  });

  @override
  State<EFIRFormScreen> createState() => _EFIRFormScreenState();
}

class _EFIRFormScreenState extends State<EFIRFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  
  // Common fields
  String? _selectedIncidentType;
  final _reporterNameController = TextEditingController();
  final _reporterPhoneController = TextEditingController();
  final _reporterIdController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _incidentTime = DateTime.now();
  
  // Dynamic form fields based on incident type
  Map<String, TextEditingController> _dynamicControllers = {};
  Map<String, dynamic> _formData = {};
  
  final List<String> _incidentTypes = [
    'missing_person',
    'theft_robbery_lost_property',
    'assault_physical_harassment_sexual_harassment',
    'fraud_scamming',
    'medical_emergency',
    'accident_traffic_violation',
    'suspicious_activity_public_disturbance',
    'other'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.reportType != null) {
      _selectedIncidentType = widget.reportType;
      _initializeDynamicFields();
    }
  }

  @override
  void dispose() {
    _reporterNameController.dispose();
    _reporterPhoneController.dispose();
    _reporterIdController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _scrollController.dispose();
    _dynamicControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('File E-FIR Report'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade800,
              Colors.blue.shade600,
              Colors.white,
            ],
            stops: [0.0, 0.3, 1.0],
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderCard(),
                SizedBox(height: 16),
                _buildReporterDetailsCard(),
                SizedBox(height: 16),
                _buildIncidentTypeCard(),
                SizedBox(height: 16),
                _buildBasicDetailsCard(),
                if (_selectedIncidentType != null) ...[
                  SizedBox(height: 16),
                  _buildDynamicFieldsCard(),
                ],
                SizedBox(height: 32),
                _buildSubmitButton(),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [Colors.red.shade700, Colors.red.shade500],
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.report_problem, color: Colors.white, size: 48),
            SizedBox(height: 12),
            Text(
              'Electronic First Information Report',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Fill out this form to report an incident',
              style: TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReporterDetailsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person, color: Colors.blue.shade600),
                SizedBox(width: 8),
                Text(
                  'Reporter Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _reporterNameController,
              decoration: InputDecoration(
                labelText: 'Full Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) => value?.isEmpty ?? true ? 'Name is required' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _reporterPhoneController,
              decoration: InputDecoration(
                labelText: 'Phone Number *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) => value?.isEmpty ?? true ? 'Phone is required' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _reporterIdController,
              decoration: InputDecoration(
                labelText: 'Digital Tourist ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge),
                hintText: 'e.g., ST12345',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncidentTypeCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.category, color: Colors.orange.shade600),
                SizedBox(width: 8),
                Text(
                  'Incident Type *',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedIncidentType,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.list),
              ),
              hint: Text('Select incident type'),
              validator: (value) => value == null ? 'Please select incident type' : null,
              items: _incidentTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_getIncidentTypeDisplay(type)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedIncidentType = value;
                  _initializeDynamicFields();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicDetailsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info, color: Colors.green.shade600),
                SizedBox(width: 8),
                Text(
                  'Incident Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: 'Location of Incident *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
                hintText: 'Precise location details',
              ),
              validator: (value) => value?.isEmpty ?? true ? 'Location is required' : null,
            ),
            SizedBox(height: 12),
            ListTile(
              leading: Icon(Icons.access_time),
              title: Text('Incident Date & Time'),
              subtitle: Text('${_incidentTime.day}/${_incidentTime.month}/${_incidentTime.year} ${_incidentTime.hour}:${_incidentTime.minute.toString().padLeft(2, '0')}'),
              onTap: _selectDateTime,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Brief Description *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
                hintText: 'Describe what happened',
              ),
              maxLines: 3,
              validator: (value) => value?.isEmpty ?? true ? 'Description is required' : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicFieldsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.dynamic_form, color: Colors.purple.shade600),
                SizedBox(width: 8),
                Text(
                  'Specific Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 16),
            ..._buildDynamicFields(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDynamicFields() {
    switch (_selectedIncidentType) {
      case 'missing_person':
        return _buildMissingPersonFields();
      case 'theft_robbery_lost_property':
        return _buildTheftFields();
      case 'assault_physical_harassment_sexual_harassment':
        return _buildAssaultFields();
      case 'fraud_scamming':
        return _buildFraudFields();
      case 'medical_emergency':
        return _buildMedicalFields();
      case 'accident_traffic_violation':
        return _buildAccidentFields();
      case 'suspicious_activity_public_disturbance':
        return _buildSuspiciousFields();
      case 'other':
        return _buildOtherFields();
      default:
        return [];
    }
  }

  List<Widget> _buildMissingPersonFields() {
    return [
      _buildTextField('personName', 'Missing Person Name *', Icons.person, required: true),
      SizedBox(height: 12),
      _buildTextField('personAge', 'Age', Icons.cake, keyboardType: TextInputType.number),
      SizedBox(height: 12),
      _buildDropdownField('gender', 'Gender', ['Male', 'Female', 'Other'], Icons.people),
      SizedBox(height: 12),
      _buildTextField('clothing', 'Clothing Description', Icons.checkroom, maxLines: 2),
      SizedBox(height: 12),
      _buildTextField('idInfo', 'ID Information', Icons.badge),
      SizedBox(height: 12),
      _buildDateTimeField('lastSeenTime', 'Last Seen Time'),
      SizedBox(height: 12),
      _buildTextField('lastSeenLocation', 'Last Seen Location *', Icons.location_on, required: true),
      SizedBox(height: 12),
      _buildTextField('companions', 'Possible Companions', Icons.group, maxLines: 2),
      SizedBox(height: 12),
      _buildBooleanField('photoAvailable', 'Photo Available?'),
    ];
  }

  List<Widget> _buildTheftFields() {
    return [
      _buildTextField('itemsStolen', 'Items Stolen (List) *', Icons.inventory, required: true, maxLines: 3),
      SizedBox(height: 12),
      _buildTextField('approxValue', 'Approximate Value', Icons.attach_money, keyboardType: TextInputType.number),
      SizedBox(height: 12),
      _buildTextField('preciseLocation', 'Precise Location of Incident *', Icons.location_on, required: true),
      SizedBox(height: 12),
      _buildTextField('witnesses', 'Witnesses (Names/Contacts)', Icons.contacts, maxLines: 2),
      SizedBox(height: 12),
      _buildBooleanField('cctvAvailable', 'CCTV Available?'),
      if (_formData['cctvAvailable'] == true) ...[
        SizedBox(height: 12),
        _buildTextField('cctvUrl', 'CCTV URL/Location', Icons.video_camera_back),
      ],
    ];
  }

  List<Widget> _buildAssaultFields() {
    return [
      _buildTextField('injuryDetails', 'Injury Details', Icons.healing, maxLines: 3),
      SizedBox(height: 12),
      _buildTextField('assailantDescription', 'Assailant Description', Icons.person_search, maxLines: 3, 
        hintText: 'Height, clothes, distinguishing marks'),
      SizedBox(height: 12),
      _buildBooleanField('medicalAssistanceRequired', 'Medical Assistance Required?'),
      SizedBox(height: 12),
      _buildBooleanField('photoEvidence', 'Photo Evidence Available?'),
      SizedBox(height: 12),
      _buildBooleanField('audioNote', 'Audio Note Available?'),
    ];
  }

  List<Widget> _buildFraudFields() {
    return [
      _buildTextField('transactionAmount', 'Transaction Amount', Icons.money, keyboardType: TextInputType.number),
      SizedBox(height: 12),
      _buildTextField('accountDetails', 'Account Details', Icons.account_balance),
      SizedBox(height: 12),
      _buildTextField('transactionId', 'Transaction ID', Icons.receipt),
      SizedBox(height: 12),
      _buildTextField('merchantDetails', 'Merchant/Vendor Details', Icons.store, maxLines: 2),
      SizedBox(height: 12),
      _buildBooleanField('screenshots', 'Screenshots Available?'),
      SizedBox(height: 12),
      _buildBooleanField('receipts', 'Receipts Available?'),
    ];
  }

  List<Widget> _buildMedicalFields() {
    return [
      _buildTextField('patientAge', 'Patient Age', Icons.cake, keyboardType: TextInputType.number),
      SizedBox(height: 12),
      _buildTextField('knownConditions', 'Known Medical Conditions', Icons.medical_information, maxLines: 2),
      SizedBox(height: 12),
      _buildTextField('allergies', 'Known Allergies', Icons.warning, maxLines: 2),
      SizedBox(height: 12),
      _buildTextField('symptoms', 'Current Symptoms *', Icons.healing, required: true, maxLines: 3),
      SizedBox(height: 12),
      _buildBooleanField('nearestHospitalCalled', 'Nearest Hospital Called?'),
      SizedBox(height: 12),
      _buildBooleanField('ambulanceRequired', 'Ambulance Required?'),
    ];
  }

  List<Widget> _buildAccidentFields() {
    return [
      _buildTextField('vehicleType', 'Vehicle Type', Icons.directions_car),
      SizedBox(height: 12),
      _buildTextField('vehicleRegistration', 'Vehicle Registration', Icons.confirmation_number),
      SizedBox(height: 12),
      _buildTextField('injuryCount', 'Number of Injured', Icons.people, keyboardType: TextInputType.number),
      SizedBox(height: 12),
      _buildBooleanField('policePatrolNotified', 'Police Patrol Notified?'),
      SizedBox(height: 12),
      _buildBooleanField('photosAvailable', 'Photos Available?'),
      SizedBox(height: 12),
      _buildBooleanField('videoAvailable', 'Video Available?'),
    ];
  }

  List<Widget> _buildSuspiciousFields() {
    return [
      _buildTextField('activityDescription', 'Activity Description *', Icons.description, required: true, maxLines: 3),
      SizedBox(height: 12),
      _buildTextField('personsInvolved', 'Persons Involved', Icons.group, maxLines: 2),
      SizedBox(height: 12),
      _buildDateTimeField('timeObserved', 'Time Observed'),
    ];
  }

  List<Widget> _buildOtherFields() {
    return [
      _buildTextField('customCategory', 'Custom Category *', Icons.category, required: true),
      SizedBox(height: 12),
      _buildTextField('attachments', 'Attachments/Additional Info', Icons.attach_file, maxLines: 3),
    ];
  }

  Widget _buildTextField(String key, String label, IconData icon, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? hintText,
  }) {
    if (!_dynamicControllers.containsKey(key)) {
      _dynamicControllers[key] = TextEditingController();
    }
    
    return TextFormField(
      controller: _dynamicControllers[key],
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(),
        prefixIcon: Icon(icon),
        hintText: hintText,
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: required ? (value) => value?.isEmpty ?? true ? '$label is required' : null : null,
      onChanged: (value) => _formData[key] = value,
    );
  }

  Widget _buildDropdownField(String key, String label, List<String> options, IconData icon) {
    return DropdownButtonFormField<String>(
      value: _formData[key],
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(),
        prefixIcon: Icon(icon),
      ),
      items: options.map((option) {
        return DropdownMenuItem(value: option, child: Text(option));
      }).toList(),
      onChanged: (value) {
        setState(() {
          _formData[key] = value;
        });
      },
    );
  }

  Widget _buildBooleanField(String key, String label) {
    return Row(
      children: [
        Icon(Icons.help_outline, color: Colors.grey),
        SizedBox(width: 8),
        Expanded(child: Text(label, style: TextStyle(fontSize: 16))),
        Switch(
          value: _formData[key] ?? false,
          onChanged: (value) {
            setState(() {
              _formData[key] = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildDateTimeField(String key, String label) {
    return ListTile(
      leading: Icon(Icons.access_time),
      title: Text(label),
      subtitle: Text(_formData[key]?.toString() ?? 'Tap to select'),
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime.now().subtract(Duration(days: 30)),
          lastDate: DateTime.now(),
        );
        if (date != null) {
          final time = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.now(),
          );
          if (time != null) {
            setState(() {
              _formData[key] = DateTime(date.year, date.month, date.day, time.hour, time.minute);
            });
          }
        }
      },
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _submitForm,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.shade600,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.send, size: 24),
            SizedBox(width: 8),
            Text('Submit E-FIR Report', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _initializeDynamicFields() {
    _dynamicControllers.values.forEach((controller) => controller.dispose());
    _dynamicControllers.clear();
    _formData.clear();
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _incidentTime,
      firstDate: DateTime.now().subtract(Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_incidentTime),
      );
      if (time != null) {
        setState(() {
          _incidentTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        });
      }
    }
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Show loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(child: CircularProgressIndicator()),
        );

        // Prepare E-FIR data
        final efirData = {
          'firId': 'FIR${DateTime.now().millisecondsSinceEpoch}',
          'reportedBy': _reporterIdController.text.isNotEmpty ? _reporterIdController.text : _reporterNameController.text,
          'reporterName': _reporterNameController.text,
          'reporterPhone': _reporterPhoneController.text,
          'reporterDigitalId': _reporterIdController.text,
          'incidentType': _getIncidentTypeDisplay(_selectedIncidentType!),
          'location': _locationController.text,
          'description': _descriptionController.text,
          'incidentTime': _incidentTime.toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
          'status': 'Filed',
          'priority': _getPriority(_selectedIncidentType!),
          'assignedOfficer': null,
          'specificDetails': _formData,
          'latitude': 0.0, // Would be obtained from location service
          'longitude': 0.0,
        };

        // Submit to database
        if (kIsWeb) {
          // For web, just simulate submission
          await Future.delayed(Duration(seconds: 2));
        } else {
          // For mobile/desktop, save to MongoDB
          await MongoDBService.efirs.insertOne(efirData);
        }

        Navigator.pop(context); // Close loading dialog
        
        // Show success dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('E-FIR Submitted'),
              ],
            ),
            content: Text('Your E-FIR has been successfully submitted with ID: ${efirData['firId']}'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to dashboard
                },
                child: Text('OK'),
              ),
            ],
          ),
        );

      } catch (e) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting E-FIR: $e')),
        );
      }
    }
  }

  String _getIncidentTypeDisplay(String type) {
    switch (type) {
      case 'missing_person':
        return 'Missing Person';
      case 'theft_robbery_lost_property':
        return 'Theft / Robbery / Lost Property';
      case 'assault_physical_harassment_sexual_harassment':
        return 'Assault / Physical Harassment / Sexual Harassment';
      case 'fraud_scamming':
        return 'Fraud / Scamming';
      case 'medical_emergency':
        return 'Medical Emergency';
      case 'accident_traffic_violation':
        return 'Accident / Traffic Violation';
      case 'suspicious_activity_public_disturbance':
        return 'Suspicious Activity / Public Disturbance';
      case 'other':
        return 'Other';
      default:
        return type;
    }
  }

  String _getPriority(String type) {
    switch (type) {
      case 'missing_person':
      case 'medical_emergency':
      case 'assault_physical_harassment_sexual_harassment':
        return 'High';
      case 'theft_robbery_lost_property':
      case 'accident_traffic_violation':
      case 'fraud_scamming':
        return 'Medium';
      default:
        return 'Low';
    }
  }
}
