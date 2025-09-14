import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/tourist.dart';
import '../../services/auth_service.dart';
import '../../services/tourist_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/constants.dart';
import 'dart:io';

class TouristRegistrationScreen extends StatefulWidget {
  const TouristRegistrationScreen({super.key});

  @override
  State<TouristRegistrationScreen> createState() => _TouristRegistrationScreenState();
}

class _TouristRegistrationScreenState extends State<TouristRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final PageController _pageController = PageController();
  
  int _currentStep = 0;
  bool _isSubmitting = false;

  // Personal Information
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passportController = TextEditingController();
  DateTime? _dateOfBirth;
  String _selectedNationality = 'India';
  File? _profileImage;

  // Emergency Contacts
  List<EmergencyContactForm> _emergencyContacts = [
    EmergencyContactForm(),
    EmergencyContactForm(),
  ];

  // Itinerary Information
  final _destinationController = TextEditingController();
  final _accommodationController = TextEditingController();
  final _purposeController = TextEditingController();
  DateTime? _arrivalDate;
  DateTime? _departureDate;
  List<String> _plannedLocations = [];
  List<String> _transportationMethods = [];

  final List<String> _countries = [
    'India', 'United States', 'United Kingdom', 'Canada', 'Australia',
    'Germany', 'France', 'Japan', 'China', 'Singapore', 'UAE', 'Other'
  ];

  final List<String> _transportOptions = [
    'Flight', 'Train', 'Bus', 'Car', 'Taxi', 'Metro', 'Auto-rickshaw', 'Walking'
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passportController.dispose();
    _destinationController.dispose();
    _accommodationController.dispose();
    _purposeController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.camera);
      
      if (image != null) {
        setState(() {
          _profileImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context, {required bool isBirthDate}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isBirthDate 
          ? (_dateOfBirth ?? DateTime.now().subtract(const Duration(days: 6570))) // 18 years ago
          : (_arrivalDate ?? DateTime.now()),
      firstDate: isBirthDate 
          ? DateTime(1950)
          : DateTime.now(),
      lastDate: isBirthDate 
          ? DateTime.now().subtract(const Duration(days: 6570)) // Must be 18+
          : DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isBirthDate) {
          _dateOfBirth = picked;
        } else {
          if (_arrivalDate == null) {
            _arrivalDate = picked;
          } else {
            _departureDate = picked;
          }
        }
      });
    }
  }

  void _addPlannedLocation() {
    showDialog(
      context: context,
      builder: (context) {
        String location = '';
        return AlertDialog(
          title: const Text('Add Planned Location'),
          content: TextField(
            decoration: const InputDecoration(
              hintText: 'Enter location name',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => location = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (location.trim().isNotEmpty) {
                  setState(() {
                    _plannedLocations.add(location.trim());
                  });
                }
                Navigator.of(context).pop();
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _nextStep() {
    if (_currentStep < 2) {
      if (_validateCurrentStep()) {
        setState(() {
          _currentStep++;
        });
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    } else {
      _submitRegistration();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _validatePersonalInfo();
      case 1:
        return _validateEmergencyContacts();
      case 2:
        return _validateItinerary();
      default:
        return true;
    }
  }

  bool _validatePersonalInfo() {
    if (_nameController.text.trim().isEmpty) {
      _showError('Please enter your name');
      return false;
    }
    if (_emailController.text.trim().isEmpty || !_emailController.text.contains('@')) {
      _showError('Please enter a valid email');
      return false;
    }
    if (_phoneController.text.trim().isEmpty) {
      _showError('Please enter your phone number');
      return false;
    }
    if (_passportController.text.trim().isEmpty) {
      _showError('Please enter your passport number');
      return false;
    }
    if (_dateOfBirth == null) {
      _showError('Please select your date of birth');
      return false;
    }
    return true;
  }

  bool _validateEmergencyContacts() {
    for (int i = 0; i < _emergencyContacts.length; i++) {
      if (!_emergencyContacts[i].isValid()) {
        _showError('Please fill all emergency contact details');
        return false;
      }
    }
    return true;
  }

  bool _validateItinerary() {
    if (_destinationController.text.trim().isEmpty) {
      _showError('Please enter your destination');
      return false;
    }
    if (_arrivalDate == null || _departureDate == null) {
      _showError('Please select arrival and departure dates');
      return false;
    }
    if (_arrivalDate!.isAfter(_departureDate!)) {
      _showError('Departure date must be after arrival date');
      return false;
    }
    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final touristService = Provider.of<TouristService>(context, listen: false);
      
      // Create tourist object
      final tourist = Tourist(
        id: '', // Will be set by the service
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        nationality: _selectedNationality,
        passportNumber: _passportController.text.trim(),
        dateOfBirth: _dateOfBirth!,
        emergencyContacts: _emergencyContacts
            .map((contact) => contact.toEmergencyContact())
            .toList(),
        itinerary: TouristItinerary(
          destinations: [
            ItineraryDestination(
              name: _destinationController.text.trim(),
              latitude: 0.0,
              longitude: 0.0,
              visitDate: _arrivalDate!,
              notes: 'Primary destination',
            )
          ],
          startDate: _arrivalDate!,
          endDate: _departureDate!,
          accommodationDetails: _accommodationController.text.trim(),
          transportationDetails: _transportationMethods.join(', '),
        ),
        preferences: TouristPreferences(
          preferredLanguage: 'en',
        ),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        safetyScore: TouristSafetyScore(
          score: 100,
          riskLevel: 'LOW',
          factors: ['New Tourist', 'Verified Identity'],
          lastUpdated: DateTime.now(),
        ),
        qrCodeData: '', // Will be generated by the service
      );

      final success = await touristService.registerTourist(
        tourist: tourist,
        profileImage: _profileImage,
      );

      if (success) {
        if (mounted) {
          // Show success dialog
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('Registration Successful!'),
              content: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Your Digital Tourist ID has been created successfully. '
                    'You can now access all Smart Tourist features.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushReplacementNamed('/home');
                  },
                  child: const Text('Continue'),
                ),
              ],
            ),
          );
        }
      } else {
        if (mounted) {
          _showError('Registration failed. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tourist Registration'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Progress indicator
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= _currentStep 
                            ? AppColors.primaryColor 
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (i < 2) const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          
          // Step titles
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Personal Info',
                  style: TextStyle(
                    color: _currentStep >= 0 ? AppColors.primaryColor : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Emergency Contacts',
                  style: TextStyle(
                    color: _currentStep >= 1 ? AppColors.primaryColor : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Itinerary',
                  style: TextStyle(
                    color: _currentStep >= 2 ? AppColors.primaryColor : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Form(
              key: _formKey,
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildPersonalInfoStep(),
                  _buildEmergencyContactsStep(),
                  _buildItineraryStep(),
                ],
              ),
            ),
          ),

          // Navigation buttons
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousStep,
                      child: const Text('Previous'),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 16),
                Expanded(
                  child: CustomButton(
                    text: _currentStep == 2 ? 'Register' : 'Next',
                    onPressed: _isSubmitting ? null : _nextStep,
                    isLoading: _isSubmitting,
                    backgroundColor: AppColors.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Personal Information',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          // Profile Image
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(60),
                  border: Border.all(color: AppColors.primaryColor, width: 3),
                ),
                child: _profileImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(60),
                        child: Image.file(
                          _profileImage!,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(
                        Icons.add_a_photo,
                        size: 40,
                        color: Colors.grey,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Tap to add profile photo',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 24),

          CustomTextField(
            controller: _nameController,
            label: 'Full Name *',
            hintText: 'Enter your full name',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _emailController,
            label: 'Email Address *',
            hintText: 'Enter your email',
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your email';
              }
              if (!value.contains('@')) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _phoneController,
            label: 'Phone Number *',
            hintText: 'Enter your phone number',
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your phone number';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Nationality Dropdown
          DropdownButtonFormField<String>(
            value: _selectedNationality,
            decoration: const InputDecoration(
              labelText: 'Nationality *',
              border: OutlineInputBorder(),
            ),
            items: _countries.map((country) {
              return DropdownMenuItem(
                value: country,
                child: Text(country),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedNationality = value!;
              });
            },
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _passportController,
            label: 'Passport Number *',
            hintText: 'Enter your passport number',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your passport number';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Date of Birth
          GestureDetector(
            onTap: () => _selectDate(context, isBirthDate: true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _dateOfBirth != null
                        ? DateFormat('dd/MM/yyyy').format(_dateOfBirth!)
                        : 'Select Date of Birth *',
                    style: TextStyle(
                      fontSize: 16,
                      color: _dateOfBirth != null ? Colors.black : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyContactsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emergency Contacts',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please provide at least 2 emergency contacts',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),

          for (int i = 0; i < _emergencyContacts.length; i++) ...[
            Text(
              'Contact ${i + 1}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _emergencyContacts[i],
            const SizedBox(height: 24),
          ],

          if (_emergencyContacts.length < 5)
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _emergencyContacts.add(EmergencyContactForm());
                });
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Another Contact'),
            ),
        ],
      ),
    );
  }

  Widget _buildItineraryStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Travel Itinerary',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          CustomTextField(
            controller: _destinationController,
            label: 'Primary Destination *',
            hintText: 'e.g., New Delhi, India',
          ),
          const SizedBox(height: 16),

          // Arrival Date
          GestureDetector(
            onTap: () => _selectDate(context, isBirthDate: false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.flight_land, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _arrivalDate != null
                        ? 'Arrival: ${DateFormat('dd/MM/yyyy').format(_arrivalDate!)}'
                        : 'Select Arrival Date *',
                    style: TextStyle(
                      fontSize: 16,
                      color: _arrivalDate != null ? Colors.black : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Departure Date
          GestureDetector(
            onTap: () => _selectDate(context, isBirthDate: false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.flight_takeoff, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _departureDate != null
                        ? 'Departure: ${DateFormat('dd/MM/yyyy').format(_departureDate!)}'
                        : 'Select Departure Date *',
                    style: TextStyle(
                      fontSize: 16,
                      color: _departureDate != null ? Colors.black : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _accommodationController,
            label: 'Accommodation Details',
            hintText: 'Hotel name, address, etc.',
            maxLines: 2,
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _purposeController,
            label: 'Purpose of Visit',
            hintText: 'Tourism, Business, Medical, etc.',
          ),
          const SizedBox(height: 16),

          // Planned Locations
          const Text(
            'Planned Locations to Visit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          
          if (_plannedLocations.isEmpty)
            const Text(
              'No locations added yet',
              style: TextStyle(color: Colors.grey),
            )
          else
            ...(_plannedLocations.map((location) => Chip(
              label: Text(location),
              onDeleted: () {
                setState(() {
                  _plannedLocations.remove(location);
                });
              },
            ))),
          
          OutlinedButton.icon(
            onPressed: _addPlannedLocation,
            icon: const Icon(Icons.add_location),
            label: const Text('Add Location'),
          ),
          const SizedBox(height: 16),

          // Transportation Methods
          const Text(
            'Transportation Methods',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          
          Wrap(
            spacing: 8,
            children: _transportOptions.map((transport) {
              final isSelected = _transportationMethods.contains(transport);
              return FilterChip(
                label: Text(transport),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _transportationMethods.add(transport);
                    } else {
                      _transportationMethods.remove(transport);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class EmergencyContactForm extends StatefulWidget {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController relationController = TextEditingController();

  EmergencyContactForm({super.key});

  bool isValid() {
    return nameController.text.trim().isNotEmpty &&
           phoneController.text.trim().isNotEmpty &&
           relationController.text.trim().isNotEmpty;
  }

  EmergencyContact toEmergencyContact() {
    return EmergencyContact(
      name: nameController.text.trim(),
      phoneNumber: phoneController.text.trim(),
      relationship: relationController.text.trim(),
      email: '', // Add default email since it's required
    );
  }

  @override
  State<EmergencyContactForm> createState() => _EmergencyContactFormState();
}

class _EmergencyContactFormState extends State<EmergencyContactForm> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomTextField(
          controller: widget.nameController,
          label: 'Contact Name *',
          hintText: 'Enter contact name',
        ),
        const SizedBox(height: 12),
        CustomTextField(
          controller: widget.phoneController,
          label: 'Phone Number *',
          hintText: 'Enter phone number',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        CustomTextField(
          controller: widget.relationController,
          label: 'Relationship *',
          hintText: 'e.g., Father, Mother, Spouse, Friend',
        ),
      ],
    );
  }
}
