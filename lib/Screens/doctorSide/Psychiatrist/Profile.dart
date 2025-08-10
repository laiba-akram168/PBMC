import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/animation.dart';
import '../../../constants/pbmc_theme.dart';

class PsychiatristProfileScreen extends StatefulWidget {
  const PsychiatristProfileScreen({super.key});

  @override
  State<PsychiatristProfileScreen> createState() => _PsychiatristProfileScreenState();
}

class _PsychiatristProfileScreenState extends State<PsychiatristProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  String? _doctorId;

  // Profile data
  String _name = '';
  String _email = '';
  String _speciality = '';
  String _photoUrl = '';
  String _education = '';
  String _experience = '';
  double _fee = 0.0;

  // Enhanced availability with days
  final List<DayAvailability> _availability = [];
  final List<String> _days = [
    'Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  @override
  void initState() {
    super.initState();

    // Initialize animations
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad),
    );

    _loadProfile();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) Navigator.pop(context);
        return;
      }

      _doctorId = user.uid;
      final doc = await FirebaseFirestore.instance
          .collection('psychiatrist')
          .doc(_doctorId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _name = data['name'] ?? '';
          _email = data['email'] ?? '';
          _speciality = data['speciality'] ?? '';
          _photoUrl = data['photoUrl'] ?? '';
          _education = data['education'] ?? '';
          _experience = data['experience'] ?? '';
          _fee = (data['fee'] as num?)?.toDouble() ?? 0.0;

          // Load availability
          _availability.clear();
          if (data['availability'] != null) {
            for (var entry in (data['availability'] as List)) {
              _availability.add(DayAvailability.fromMap(entry));
            }
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _controller.forward();
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('psychiatrist')
          .doc(_doctorId)
          .set({
        'name': _name,
        'email': _email,
        'speciality': _speciality,
        'photoUrl': _photoUrl,
        'education': _education,
        'experience': _experience,
        'fee': _fee,
        'availability': _availability.map((a) => a.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile saved successfully'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            backgroundColor: PBMCTheme.successColor,
          ),
        );
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _addDayAvailability(String day) {
    setState(() {
      _availability.add(DayAvailability(
        day: day,
        timeSlots: [],
      ));
      _controller.forward(from: 0); // Trigger animation for new item
    });
  }

  void _removeDayAvailability(int index) {
    setState(() {
      _availability.removeAt(index);
    });
  }

  void _addTimeSlot(int dayIndex, String timeSlot) {
    setState(() {
      _availability[dayIndex].timeSlots.add(timeSlot);
    });
  }

  void _removeTimeSlot(int dayIndex, int slotIndex) {
    setState(() {
      _availability[dayIndex].timeSlots.removeAt(slotIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: PBMCTheme.accentColor))
          : Stack(
        children: [
          // Animated background elements
          _buildAnimatedBackground(),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Profile header with animations
                  _buildProfileHeader(),

                  // Animated form content
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Basic Info Section
                              _buildSectionHeader('Basic Information'),
                              _buildReadOnlyField('Name', _name),
                              _buildReadOnlyField('Email', _email),
                              _buildReadOnlyField('Speciality', _speciality),

                              // Professional Details
                              _buildSectionHeader('Professional Details'),
                              _buildEditableField(
                                'Education',
                                _education,
                                    (value) => _education = value ?? '',
                              ),
                              _buildEditableField(
                                'Experience',
                                _experience,
                                    (value) => _experience = value ?? '',
                              ),
                              _buildEditableField(
                                'Consultation Fee (PKR)',
                                _fee.toStringAsFixed(0),
                                    (value) => _fee = double.tryParse(value ?? '0') ?? 0,
                                keyboardType: TextInputType.number,
                              ),

                              // Availability Section with animations
                              _buildSectionHeader('Weekly Availability'),
                              if (_isEditing) _buildAddDayButton(),
                              ..._availability.asMap().entries.map((entry) {
                                final index = entry.key;
                                final day = entry.value;
                                return SizeTransition(
                                  sizeFactor: CurvedAnimation(
                                    parent: _controller,
                                    curve: Interval(
                                      0.1 + (0.1 * index),
                                      1.0,
                                      curve: Curves.easeOut,
                                    ),
                                  ),
                                  child: FadeTransition(
                                    opacity: CurvedAnimation(
                                      parent: _controller,
                                      curve: Interval(
                                        0.1 + (0.1 * index),
                                        1.0,
                                        curve: Curves.easeIn,
                                      ),
                                    ),
                                    child: _buildDayAvailabilityCard(day, index),
                                  ),
                                );
                              }).toList(),

                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Loading overlay
          if (_isSaving) _buildLoadingOverlay(),
        ],
      ),
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton.extended(
        onPressed: _isEditing ? _saveProfile : () => setState(() => _isEditing = true),
        backgroundColor: PBMCTheme.primaryColor,
        foregroundColor: PBMCTheme.textPrimary,
        icon: Icon(_isEditing ? Icons.save : Icons.edit),
        label: Text(_isEditing ? 'SAVE PROFILE' : 'EDIT PROFILE'),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Stack(
      children: [
        // Gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PBMCTheme.cardColor.withOpacity(0.9),
                PBMCTheme.cardColor.withOpacity(0.7),
              ],
            ),
          ),
        ),

        // Animated floating circles
        Positioned(
          top: -50,
          right: -50,
          child: AnimatedContainer(
            duration: const Duration(seconds: 30),
            curve: Curves.easeInOut,
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: PBMCTheme.primaryColor.withOpacity(0.1),
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          left: -100,
          child: AnimatedContainer(
            duration: const Duration(seconds: 40),
            curve: Curves.easeInOut,
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: PBMCTheme.secondaryColor.withOpacity(0.1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader() {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        // Animated header background
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          height: 180,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PBMCTheme.primaryColor.withOpacity(_isEditing ? 0.9 : 0.8),
                PBMCTheme.cardColor.withOpacity(0.1),
              ],
            ),
          ),
        ),

        // Back button
        Positioned(
          top: 16,
          left: 16,
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: PBMCTheme.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
        ),

        // Profile content
        Column(
          children: [
            const SizedBox(height: 40),

            // Profile picture with edit animation
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.0, 0.3, curve: Curves.easeOutBack),
              ),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: PBMCTheme.accentColor.withOpacity(0.3),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _photoUrl.isNotEmpty
                      ? Image.network(
                    _photoUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                  )
                      : Icon(
                    Icons.person,
                    size: 60,
                    color: PBMCTheme.textPrimary.withOpacity(0.6),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Name with fade animation
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.3, 0.5, curve: Curves.easeIn),
              ),
              child: Text(
                _name,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
            ),

            // Speciality with fade animation
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.4, 0.6, curve: Curves.easeIn),
              ),
              child: Text(
                _speciality,
                style: TextStyle(
                  fontSize: 16,
                  color: PBMCTheme.textSecondary,
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Animated top border
          SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(-1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _controller,
              curve: const Interval(0.6, 0.8, curve: Curves.easeOut),
            )),
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    PBMCTheme.primaryColor.withOpacity(0.3),
                    PBMCTheme.primaryColor,
                    PBMCTheme.primaryColor.withOpacity(0.3),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Title with decorative elements
          FadeTransition(
            opacity: CurvedAnimation(
              parent: _controller,
              curve: const Interval(0.7, 0.9, curve: Curves.easeIn),
            ),
            child: Row(
              children: [
                // Left decorative element
                Container(
                  height: 8,
                  width: 8,
                  decoration: BoxDecoration(
                    color: PBMCTheme.primaryColor,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: PBMCTheme.primaryColor.withOpacity(0.5),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Title text
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                    letterSpacing: 0.5,
                    shadows: [
                      Shadow(
                        color: PBMCTheme.primaryColor.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Right decorative element
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          PBMCTheme.primaryColor,
                          PBMCTheme.primaryColor.withOpacity(0.1),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: PBMCTheme.primaryColor.withOpacity(0.2),
                          blurRadius: 2,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Animated bottom border
          SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _controller,
              curve: const Interval(0.8, 1.0, curve: Curves.easeOut),
            )),
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    PBMCTheme.primaryColor.withOpacity(0.3),
                    PBMCTheme.primaryColor,
                    PBMCTheme.primaryColor.withOpacity(0.3),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isNotEmpty ? value : 'Not specified',
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 16,
            ),
          ),
          const Divider(height: 16),
        ],
      ),
    );
  }

  Widget _buildEditableField(
      String label,
      String value,
      void Function(String?) onSaved, {
        TextInputType? keyboardType,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          _isEditing
              ? TextFormField(
            initialValue: value,
            onSaved: onSaved,
            keyboardType: keyboardType,
            style: TextStyle(color: PBMCTheme.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.cardColor.withOpacity(0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          )
              : Text(
            value.isNotEmpty ? value : 'Not specified',
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 16,
            ),
          ),
          const Divider(height: 16),
        ],
      ),
    );
  }

  Widget _buildAddDayButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: PBMCTheme.primaryColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _showDaySelectionDialog(),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: PBMCTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Add Day',
                  style: TextStyle(
                    color: PBMCTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDaySelectionDialog() {
    final availableDays = _days.where((day) =>
    !_availability.any((a) => a.day == day)).toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PBMCTheme.cardColor,
        title: Text(
          'Select Day',
          style: TextStyle(color: PBMCTheme.textPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: availableDays.length,
            itemBuilder: (context, index) {
              final day = availableDays[index];
              return ListTile(
                title: Text(
                  day,
                  style: TextStyle(color: PBMCTheme.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _addDayAvailability(day);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDayAvailabilityCard(DayAvailability day, int dayIndex) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: PBMCTheme.cardColor.withOpacity(0.8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  day.day,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                if (_isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeDayAvailability(dayIndex),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (day.timeSlots.isEmpty)
              Text(
                'No time slots added',
                style: TextStyle(color: PBMCTheme.textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: day.timeSlots
                    .asMap()
                    .entries
                    .map((entry) => Chip(
                  label: Text(entry.value),
                  backgroundColor: PBMCTheme.primaryColor.withOpacity(0.2),
                  labelStyle: TextStyle(color: PBMCTheme.textPrimary),
                  deleteIcon: _isEditing
                      ? const Icon(Icons.close, size: 16)
                      : null,
                  onDeleted: _isEditing
                      ? () => _removeTimeSlot(dayIndex, entry.key)
                      : null,
                ))
                    .toList(),
              ),
            if (_isEditing) _buildAddTimeSlotField(dayIndex),
          ],
        ),
      ),
    );
  }

  Widget _buildAddTimeSlotField(int dayIndex) {
    String newSlot = '';

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (value) => newSlot = value,
              style: TextStyle(color: PBMCTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'HH:MM - HH:MM',
                hintStyle: TextStyle(color: PBMCTheme.textSecondary),
                filled: true,
                fillColor: PBMCTheme.cardColor.withOpacity(0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            mini: true,
            backgroundColor: PBMCTheme.primaryColor,
            child: const Icon(Icons.add, size: 20),
            onPressed: () {
              if (newSlot.trim().isNotEmpty) {
                _addTimeSlot(dayIndex, newSlot.trim());
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(PBMCTheme.primaryColor),
                ),
                const SizedBox(height: 16),
                Text(
                  'Saving Changes...',
                  style: TextStyle(
                    color: PBMCTheme.textPrimary,
                    fontSize: 16,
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

class DayAvailability {
  final String day;
  final List<String> timeSlots;

  DayAvailability({
    required this.day,
    required this.timeSlots,
  });

  factory DayAvailability.fromMap(Map<String, dynamic> map) {
    return DayAvailability(
      day: map['day'] as String,
      timeSlots: List<String>.from(map['timeSlots'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'timeSlots': timeSlots,
    };
  }
}