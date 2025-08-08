import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class CustomPlanRequestScreen extends StatefulWidget {
  final String nutritionistId;

  const CustomPlanRequestScreen({
    super.key,
    required this.nutritionistId,
  });

  @override
  State<CustomPlanRequestScreen> createState() => _CustomPlanRequestScreenState();
}

class _CustomPlanRequestScreenState extends State<CustomPlanRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _healthGoalsController = TextEditingController();
  final TextEditingController _additionalDetailsController = TextEditingController();
  bool _isSubmitting = false;
  bool _showSuccess = false;
  String? _errorMessage;

  // Health goals options
  final List<String> _healthGoalOptions = [
    'Balanced diet',
    'Weight loss',
    'Muscle gain',
    'Improved digestion',
    'Increased energy',
    'Disease management',
    'Sports performance',
    'Pregnancy nutrition',
    'Child nutrition',
    'Elderly nutrition'
  ];
  final List<String> _selectedGoals = [];

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // ✅ Get current mother user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in as a mother.')),
        );
        return;
      }

      final motherId = user.uid;

      // ✅ Get mother name from Firestore
      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      final motherData = motherSnapshot.data() as Map<String, dynamic>?;
      final motherName = (motherData != null &&
          motherData.containsKey('firstName') &&
          motherData.containsKey('lastName'))
          ? '${motherData['firstName']} ${motherData['lastName']}'
          : 'Mother';



      await FirebaseFirestore.instance.collection('recovery_requests').add({
        'nutritionistId': widget.nutritionistId,
        'motherId': motherId,
        'motherName': motherName,
        'healthGoals': _selectedGoals,
        'additionalDetails': _additionalDetailsController.text,
        'status': 'pending',
        'requestDate': Timestamp.now(),
        'timestamp': Timestamp.now(),
      });



      setState(() {
        _showSuccess = true;
      });

      // Clear form after successful submission
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _showSuccess = false;
            _selectedGoals.clear();
            _additionalDetailsController.clear();
          });
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error submitting request. Please try again later.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _healthGoalsController.dispose();
    _additionalDetailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Request Custom Plan'),
        centerTitle: true,
        backgroundColor: PBMCTheme.primaryColor,
        foregroundColor: PBMCTheme.accentColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Custom Nutrition Plan',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Fill out the form below to request a personalized nutrition plan',
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 32),

              // Health Goals Section
              Text(
                'Health Goals*',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _healthGoalOptions.map((goal) {
                  final isSelected = _selectedGoals.contains(goal);
                  return FilterChip(
                    label: Text(goal),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedGoals.add(goal);
                        } else {
                          _selectedGoals.remove(goal);
                        }
                      });
                    },
                    backgroundColor: PBMCTheme.cardColor,
                    selectedColor: PBMCTheme.primaryColor.withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: isSelected ? PBMCTheme.primaryColor : PBMCTheme.textPrimary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isSelected
                            ? PBMCTheme.primaryColor
                            : PBMCTheme.secondaryColor.withOpacity(0.3),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (_selectedGoals.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Please select at least one health goal',
                    style: TextStyle(
                      color: PBMCTheme.errorColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Additional Details
              Text(
                'Additional Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _additionalDetailsController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Describe your specific needs, allergies, preferences...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: PBMCTheme.secondaryColor.withOpacity(0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: PBMCTheme.primaryColor,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please provide some details';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    foregroundColor: PBMCTheme.accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                      : const Text(
                    'Submit Request',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Success Message
              if (_showSuccess)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.green,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Request submitted successfully!',
                          style: TextStyle(
                            color: Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Error Message
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PBMCTheme.errorColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: PBMCTheme.errorColor,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error,
                        color: PBMCTheme.errorColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: PBMCTheme.errorColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}