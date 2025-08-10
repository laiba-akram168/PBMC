import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:uuid/uuid.dart';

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
  final TextEditingController _additionalDetailsController = TextEditingController();

  bool _isSubmitting = false;
  bool _showSuccess = false;
  String? _errorMessage;

  // Payment gating
  num? _doctorFee;
  bool _isLoadingFee = true;
  bool _hasPaid = false;
  bool _isPaying = false;
  String? _paymentId;

  // Health goals options
  final List<String> _healthGoalOptions = const [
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

  @override
  void initState() {
    super.initState();
    _loadDoctorFee();
  }

  Future<void> _loadDoctorFee() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('doctor-profiles')
          .doc(widget.nutritionistId)
          .get();

      if (!doc.exists) {
        throw Exception('Doctor not found');
      }
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _doctorFee = (data['fee'] is int || data['fee'] is double) ? data['fee'] as num : null;
        _isLoadingFee = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Unable to load doctor fee. Please try again.';
        _isLoadingFee = false;
      });
    }
  }

  Future<void> _startPayment() async {
    if (_doctorFee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor fee not available.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in as a mother.')),
      );
      return;
    }

    setState(() => _isPaying = true);

    try {
      // ⚠️ Mock payment: create a payment record and mark success immediately.
      // Replace this with your real gateway and update status upon webhook/SDK callback.
      final pid = const Uuid().v4();

      await FirebaseFirestore.instance.collection('payments').doc(pid).set({
        'paymentId': pid,
        'motherId': user.uid,
        'doctorId': widget.nutritionistId,
        'amount': _doctorFee,
        'currency': 'PKR',
        'purpose': 'custom_plan_request',
        'status': 'success', // change to 'pending' if using a real gateway
        'createdAt': Timestamp.now(),
      });

      setState(() {
        _hasPaid = true;
        _paymentId = pid;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment successful (PKR ${_doctorFee!.toStringAsFixed(0)}).')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment failed. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGoals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one health goal.')),
      );
      return;
    }

    if (!_hasPaid || _paymentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete the payment before submitting.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in as a mother.')),
        );
        return;
      }
      final motherId = user.uid;

      // Get mother name
      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      final motherData = motherSnapshot.data() as Map<String, dynamic>?;
      final motherName = (motherData != null &&
          (motherData['firstName'] ?? '').toString().trim().isNotEmpty &&
          (motherData['lastName'] ?? '').toString().trim().isNotEmpty)
          ? '${motherData['firstName']} ${motherData['lastName']}'
          : (motherData?['name'] ?? 'Mother');

      // 🔥 WRITE
      await FirebaseFirestore.instance.collection('recovery_requests').add({
        'nutritionistId': widget.nutritionistId,
        'motherId': motherId,
        'motherName': motherName,
        'healthGoals': _selectedGoals,
        'additionalDetails': _additionalDetailsController.text.trim(),
        'status': 'pending',
        'requestDate': Timestamp.now(),
        'timestamp': Timestamp.now(),
        'paymentId': _paymentId,
        'amountPaid': _doctorFee ?? 0,
        'currency': 'PKR',
      });

      if (!mounted) return;
      setState(() {
        _showSuccess = true;
        _isSubmitting = false;
      });

      // Optional: clear form but keep payment so user isn't charged twice
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        setState(() {
          _showSuccess = false;
          _selectedGoals.clear();
          _additionalDetailsController.clear();
        });
      });
    } catch (e) {
      // 👇 show the real error so you can fix rules/fields/etc.
      debugPrint('recovery_requests add failed: $e');
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Failed to submit request: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit: $e')),
      );
    }
  }
  Future<void> loadDoctorFee() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('doctor-profiles')
          .doc(widget.nutritionistId)
          .get();

      if (!doc.exists) throw Exception('Doctor not found');

      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        final fee = data['fee'];
        _doctorFee = (fee is num) ? fee : null;
        _isLoadingFee = false;
      });
    } catch (e) {
      debugPrint('load fee failed: $e');
      setState(() {
        _errorMessage = 'Unable to load doctor fee. Please try again. ($e)';
        _isLoadingFee = false;
      });
    }
  }

  @override
  void dispose() {
    _additionalDetailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_isSubmitting && _hasPaid && _paymentId != null;

    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Request Custom Plan'),
        centerTitle: true,
        backgroundColor: PBMCTheme.cardColor,
        foregroundColor: PBMCTheme.accentColor,
        elevation: 0,
      ),
      body: PBMCTheme.buildBackground(
        child:SingleChildScrollView(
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
                'Fill out the form and pay the fee to request a personalized plan.',
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
              const SizedBox(height: 16),


              Card(
                color: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Doctor’s Fee', style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)
                      ),
                      const SizedBox(height: 8),
                      if (_isLoadingFee)
                        const LinearProgressIndicator()
                      else if (_doctorFee == null)
                        Text('Fee not available', style: TextStyle(color: PBMCTheme.errorColor))
                      else
                        Row(
                          children: [
                            Text(
                              'PKR ${_doctorFee!.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.accentColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (_hasPaid)
                              Chip(
                                label: const Text('Paid'),
                                backgroundColor: Colors.green.withOpacity(0.15),
                                side: const BorderSide(color: Colors.green),
                                labelStyle: const TextStyle(color: Colors.green),
                              )
                            else
                              Chip(
                                label: const Text('Not Paid'),
                                backgroundColor: PBMCTheme.errorColor.withOpacity(0.08),
                                side: BorderSide(color: PBMCTheme.errorColor),
                                labelStyle: TextStyle(color: PBMCTheme.errorColor),
                              ),
                            const Spacer(),
                            ElevatedButton(
                              onPressed: (_doctorFee == null || _hasPaid || _isPaying) ? null : _startPayment,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _hasPaid ? Colors.green : PBMCTheme.primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: _isPaying
                                  ? const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                                  : Text(_hasPaid ? 'Paid' : 'Pay Now'),
                            ),
                          ],
                        ),
                      if (_paymentId != null) ...[
                        const SizedBox(height: 8),
                        Text('Payment ID: $_paymentId', style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 12)),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Health Goals
              Text('Health Goals*', style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: PBMCTheme.textPrimary)),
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
                    style: TextStyle(color: PBMCTheme.errorColor, fontSize: 12),
                  ),
                ),

              const SizedBox(height: 24),

              // Additional Details
              Text('Additional Details', style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: PBMCTheme.textPrimary)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _additionalDetailsController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Describe your specific needs, allergies, preferences...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: PBMCTheme.secondaryColor.withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: PBMCTheme.primaryColor),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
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
                  onPressed: canSubmit ? _submitRequest : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    foregroundColor: PBMCTheme.accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                    width: 24, height: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                  )
                      : const Text('Submit Request', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 16),

              // Success
              if (_showSuccess)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Request submitted successfully!', style: TextStyle(color: Colors.green))),
                    ],
                  ),
                ),

              // Error
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PBMCTheme.errorColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: PBMCTheme.errorColor, width: 1),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error, color: PBMCTheme.errorColor),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_errorMessage!, style: TextStyle(color: PBMCTheme.errorColor))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    )
    );
  }
}
