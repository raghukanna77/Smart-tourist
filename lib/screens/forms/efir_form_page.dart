import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../widgets/enhanced_button.dart';

/// EFIRFormPage - Electronic First Information Report Form
/// 
/// A comprehensive form for filing electronic FIRs with the following features:
/// - Dynamic form fields based on incident type selection
/// - File upload support for evidence (photos, videos, documents)
/// - Firebase Firestore integration for data storage
/// - Firebase Storage integration for file attachments
/// - Support for 8 different incident types:
///   1. Missing Person
///   2. Theft/Robbery/Lost Property  
///   3. Assault/Harassment
///   4. Fraud/Scamming
///   5. Medical Emergency
///   6. Accident/Traffic Violation
///   7. Suspicious Activity/Public Disturbance
///   8. Other (custom incidents)
/// 
/// Each incident type shows only relevant form fields to improve user experience.
/// Form validation ensures all required fields are completed before submission.
class EFIRFormPage extends StatefulWidget {
  const EFIRFormPage({super.key});

  @override
  State<EFIRFormPage> createState() => _EFIRFormPageState();
}

class _EFIRFormPageState extends State<EFIRFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  
  // Selected incident type
  String? _selectedIncidentType;
  
  // Form controllers for different incident types
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _checkboxValues = {};
  final List<XFile> _attachments = [];
  final List<Map<String, dynamic>> _stolenItems = [];
  
  bool _isSubmitting = false;
  
  // Incident type options
  final List<Map<String, String>> _incidentTypes = [
    {'value': 'missing_person', 'label': 'Missing Person'},
    {'value': 'theft_robbery_lost', 'label': 'Theft / Robbery / Lost Property'},
    {'value': 'assault_harassment', 'label': 'Assault / Physical Harassment / Sexual Harassment'},
    {'value': 'fraud_scamming', 'label': 'Fraud / Scamming'},
    {'value': 'medical_emergency', 'label': 'Medical Emergency'},
    {'value': 'accident_traffic', 'label': 'Accident / Traffic Violation'},
    {'value': 'suspicious_activity', 'label': 'Suspicious Activity / Public Disturbance'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    // Initialize all possible controllers
    final fields = [
      // Missing Person fields
      'person_name', 'person_age', 'person_gender', 'person_clothing', 'person_id',
      'last_seen_time', 'last_seen_location', 'possible_companions',
      
      // Theft/Robbery fields
      'approx_value', 'location_of_incident', 'witnesses', 'cctv_url',
      
      // Assault/Harassment fields
      'injury_details', 'assailant_description',
      
      // Fraud/Scamming fields
      'transaction_amount', 'transaction_account', 'transaction_id',
      'merchant_vendor_details',
      
      // Medical Emergency fields
      'patient_age', 'patient_conditions', 'patient_allergies', 'symptoms',
      
      // Accident/Traffic fields
      'vehicle_type', 'vehicle_registration', 'injury_count',
      
      // Suspicious Activity fields
      'activity_description', 'persons_involved', 'time_observed',
      
      // Other fields
      'custom_category',
    ];

    for (String field in fields) {
      _controllers[field] = TextEditingController();
    }

    // Initialize checkbox values
    _checkboxValues['medical_assistance_required'] = false;
    _checkboxValues['cctv_available'] = false;
    _checkboxValues['nearest_hospital_called'] = false;
    _checkboxValues['ambulance_required'] = false;
    _checkboxValues['police_patrol_notified'] = false;
  }

  @override
  void dispose() {
    _controllers.forEach((key, controller) => controller.dispose());
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildIncidentTypeDropdown() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.report_problem,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Select Incident Type',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedIncidentType,
            decoration: InputDecoration(
              hintText: 'Choose the type of incident to report',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
            ),
            items: _incidentTypes.map((incident) {
              return DropdownMenuItem<String>(
                value: incident['value'],
                child: Text(incident['label']!),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedIncidentType = value;
                _clearForm();
              });
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please select an incident type';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  void _clearForm() {
    _controllers.forEach((key, controller) => controller.clear());
    _checkboxValues.forEach((key, value) => _checkboxValues[key] = false);
    _attachments.clear();
    _stolenItems.clear();
  }

  Widget _buildDynamicForm() {
    if (_selectedIncidentType == null) return const SizedBox.shrink();

    switch (_selectedIncidentType!) {
      case 'missing_person':
        return _buildMissingPersonForm();
      case 'theft_robbery_lost':
        return _buildTheftRobberyForm();
      case 'assault_harassment':
        return _buildAssaultHarassmentForm();
      case 'fraud_scamming':
        return _buildFraudScammingForm();
      case 'medical_emergency':
        return _buildMedicalEmergencyForm();
      case 'accident_traffic':
        return _buildAccidentTrafficForm();
      case 'suspicious_activity':
        return _buildSuspiciousActivityForm();
      case 'other':
        return _buildOtherForm();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMissingPersonForm() {
    return _buildFormSection(
      title: 'Missing Person Details',
      icon: Icons.person_search,
      children: [
        _buildTextField('person_name', 'Full Name', isRequired: true),
        _buildTextField('person_age', 'Age', keyboardType: TextInputType.number),
        _buildDropdownField(
          'person_gender',
          'Gender',
          ['Male', 'Female', 'Other', 'Prefer not to say'],
        ),
        _buildTextField('person_clothing', 'Clothing Description', maxLines: 2),
        _buildTextField('person_id', 'ID Information (if available)'),
        _buildTextField('last_seen_time', 'Last Seen Date & Time', isRequired: true),
        _buildTextField('last_seen_location', 'Last Seen Location', isRequired: true),
        _buildTextField('possible_companions', 'Possible Companions', maxLines: 2),
        _buildFileUploadSection('Photo of Missing Person'),
      ],
    );
  }

  Widget _buildTheftRobberyForm() {
    return _buildFormSection(
      title: 'Theft / Robbery / Lost Property Details',
      icon: Icons.security,
      children: [
        _buildStolenItemsList(),
        _buildTextField(
          'approx_value',
          'Approximate Total Value',
          keyboardType: TextInputType.number,
          prefix: '\$',
        ),
        _buildTextField('location_of_incident', 'Location of Incident', isRequired: true),
        _buildTextField('witnesses', 'Witness Information', maxLines: 2),
        _buildCheckboxField('cctv_available', 'CCTV Available'),
        if (_checkboxValues['cctv_available'] == true)
          _buildTextField('cctv_url', 'CCTV URL or Reference'),
        _buildFileUploadSection('Evidence Photos/Videos'),
      ],
    );
  }

  Widget _buildAssaultHarassmentForm() {
    return _buildFormSection(
      title: 'Assault / Harassment Details',
      icon: Icons.local_hospital,
      children: [
        _buildTextField('injury_details', 'Injury Details', maxLines: 3, isRequired: true),
        _buildTextField('assailant_description', 'Assailant Description', maxLines: 3),
        _buildCheckboxField('medical_assistance_required', 'Medical Assistance Required'),
        _buildFileUploadSection('Photo Evidence / Audio Notes'),
      ],
    );
  }

  Widget _buildFraudScammingForm() {
    return _buildFormSection(
      title: 'Fraud / Scamming Details',
      icon: Icons.warning,
      children: [
        _buildTextField(
          'transaction_amount',
          'Transaction Amount',
          keyboardType: TextInputType.number,
          prefix: '\$',
          isRequired: true,
        ),
        _buildTextField('transaction_account', 'Account/Payment Method'),
        _buildTextField('transaction_id', 'Transaction ID'),
        _buildTextField('merchant_vendor_details', 'Merchant/Vendor Details', maxLines: 2),
        _buildFileUploadSection('Screenshots / Receipts'),
      ],
    );
  }

  Widget _buildMedicalEmergencyForm() {
    return _buildFormSection(
      title: 'Medical Emergency Details',
      icon: Icons.medical_services,
      children: [
        _buildTextField(
          'patient_age',
          'Patient Age',
          keyboardType: TextInputType.number,
          isRequired: true,
        ),
        _buildTextField('patient_conditions', 'Known Medical Conditions', maxLines: 2),
        _buildTextField('patient_allergies', 'Known Allergies', maxLines: 2),
        _buildTextField('symptoms', 'Current Symptoms', maxLines: 3, isRequired: true),
        _buildCheckboxField('nearest_hospital_called', 'Nearest Hospital Called'),
        _buildCheckboxField('ambulance_required', 'Ambulance Required'),
      ],
    );
  }

  Widget _buildAccidentTrafficForm() {
    return _buildFormSection(
      title: 'Accident / Traffic Violation Details',
      icon: Icons.car_crash,
      children: [
        _buildTextField('vehicle_type', 'Vehicle Type', isRequired: true),
        _buildTextField('vehicle_registration', 'Vehicle Registration'),
        _buildTextField(
          'injury_count',
          'Number of Injured Persons',
          keyboardType: TextInputType.number,
        ),
        _buildCheckboxField('police_patrol_notified', 'Police Patrol Notified'),
        _buildFileUploadSection('Photos / Videos of Accident'),
      ],
    );
  }

  Widget _buildSuspiciousActivityForm() {
    return _buildFormSection(
      title: 'Suspicious Activity / Public Disturbance Details',
      icon: Icons.visibility,
      children: [
        _buildTextField(
          'activity_description',
          'Description of Activity',
          maxLines: 4,
          isRequired: true,
        ),
        _buildTextField('persons_involved', 'Persons Involved', maxLines: 2),
        _buildTextField('time_observed', 'Time Observed', isRequired: true),
        _buildFileUploadSection('Evidence Photos/Videos'),
      ],
    );
  }

  Widget _buildOtherForm() {
    return _buildFormSection(
      title: 'Other Incident Details',
      icon: Icons.description,
      children: [
        _buildTextField('custom_category', 'Incident Category', isRequired: true),
        _buildFileUploadSection('Attachments'),
      ],
    );
  }

  Widget _buildFormSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    String key,
    String label, {
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? prefix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: _controllers[key],
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label + (isRequired ? ' *' : ''),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
          prefixText: prefix,
        ),
        validator: isRequired
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildDropdownField(String key, String label, List<String> options) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
        ),
        items: options.map((option) {
          return DropdownMenuItem(value: option, child: Text(option));
        }).toList(),
        onChanged: (value) {
          _controllers[key]?.text = value ?? '';
        },
      ),
    );
  }

  Widget _buildCheckboxField(String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: CheckboxListTile(
        title: Text(label),
        value: _checkboxValues[key] ?? false,
        onChanged: (value) {
          setState(() {
            _checkboxValues[key] = value ?? false;
          });
        },
        controlAffinity: ListTileControlAffinity.leading,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildStolenItemsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Stolen/Lost Items',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            ElevatedButton.icon(
              onPressed: _addStolenItem,
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._stolenItems.asMap().entries.map((entry) {
          int index = entry.key;
          Map<String, dynamic> item = entry.value;
          return _buildStolenItemCard(index, item);
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStolenItemCard(int index, Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Item ${index + 1}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => _removeStolenItem(index),
                  icon: const Icon(Icons.delete),
                  color: Theme.of(context).colorScheme.error,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: item['name'],
              decoration: const InputDecoration(
                labelText: 'Item Name *',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => _stolenItems[index]['name'] = value,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: item['value'],
              decoration: const InputDecoration(
                labelText: 'Estimated Value',
                prefixText: '\$',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) => _stolenItems[index]['value'] = value,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: item['description'],
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
              onChanged: (value) => _stolenItems[index]['description'] = value,
            ),
          ],
        ),
      ),
    );
  }

  void _addStolenItem() {
    setState(() {
      _stolenItems.add({
        'name': '',
        'value': '',
        'description': '',
      });
    });
  }

  void _removeStolenItem(int index) {
    setState(() {
      _stolenItems.removeAt(index);
    });
  }

  Widget _buildFileUploadSection(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            ElevatedButton.icon(
              onPressed: _pickFiles,
              icon: const Icon(Icons.attach_file),
              label: const Text('Add Files'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_attachments.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: _attachments.asMap().entries.map((entry) {
                int index = entry.key;
                XFile file = entry.value;
                return ListTile(
                  leading: const Icon(Icons.attachment),
                  title: Text(file.name),
                  trailing: IconButton(
                    onPressed: () => _removeFile(index),
                    icon: const Icon(Icons.delete),
                    color: Theme.of(context).colorScheme.error,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Future<void> _pickFiles() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> files = await picker.pickMultipleMedia();
    
    setState(() {
      _attachments.addAll(files);
    });
  }

  void _removeFile(int index) {
    setState(() {
      _attachments.removeAt(index);
    });
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 24),
      child: EnhancedButton(
        text: _isSubmitting ? 'Submitting...' : 'Submit e-FIR',
        onPressed: _isSubmitting ? null : _submitForm,
        isLoading: _isSubmitting,
        type: ButtonType.elevated,
        backgroundColor: Theme.of(context).colorScheme.primary,
        textColor: Theme.of(context).colorScheme.onPrimary,
        height: 56,
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Upload attachments to Firebase Storage
      List<String> attachmentUrls = [];
      for (XFile file in _attachments) {
        String downloadUrl = await _uploadFile(file);
        attachmentUrls.add(downloadUrl);
      }

      // Prepare form data
      Map<String, dynamic> efirData = {
        'incidentType': _selectedIncidentType,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'submitted',
        'attachmentUrls': attachmentUrls,
      };

      // Add form fields based on incident type
      _controllers.forEach((key, controller) {
        if (controller.text.isNotEmpty) {
          efirData[key] = controller.text;
        }
      });

      // Add checkbox values
      _checkboxValues.forEach((key, value) {
        efirData[key] = value;
      });

      // Add stolen items for theft/robbery cases
      if (_selectedIncidentType == 'theft_robbery_lost' && _stolenItems.isNotEmpty) {
        efirData['stolenItems'] = _stolenItems;
      }

      // Submit to Firestore
      await FirebaseFirestore.instance.collection('efirs').add(efirData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('e-FIR submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting e-FIR: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<String> _uploadFile(XFile file) async {
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('efir_attachments')
        .child('${DateTime.now().millisecondsSinceEpoch}_${file.name}');

    final uploadTask = storageRef.putFile(File(file.path));
    final snapshot = await uploadTask.whenComplete(() {});
    return await snapshot.ref.getDownloadURL();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('File e-FIR'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      body: Form(
        key: _formKey,
        child: Scrollbar(
          controller: _scrollController,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildIncidentTypeDropdown(),
                _buildDynamicForm(),
                if (_selectedIncidentType != null) _buildSubmitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}