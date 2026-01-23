import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/Authentications/login.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:uuid/uuid.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

class NutritionistProfileScreen extends StatefulWidget {
  const NutritionistProfileScreen({super.key});

  @override
  State<NutritionistProfileScreen> createState() =>
      _NutritionistProfileScreenState();
}

class _NutritionistProfileScreenState extends State<NutritionistProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isImageUploading = false;
  bool _isImageHovered = false;
  late AnimationController _animationController;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _educationController = TextEditingController();
  final _specializationController = TextEditingController();
  final _certificationsController = TextEditingController();
  final _feeController = TextEditingController();
  final _bioController = TextEditingController();

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? doctorId;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadDoctorData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _educationController.dispose();
    _specializationController.dispose();
    _certificationsController.dispose();
    _feeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctorData() async {
    _animationController.forward(from: 0);
    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      if (user == null) return;
      doctorId = user.uid;

      final docSnap = await _firestore
          .collection('Doctors')
          .doc(doctorId)
          .get();
      if (docSnap.exists) {
        final data = docSnap.data();
        _nameController.text = data?['name'] ?? '';
        _emailController.text = data?['email'] ?? '';
      }

      final profileSnap = await _firestore
          .collection('doctor-profiles')
          .doc(doctorId)
          .get();
      if (profileSnap.exists) {
        final data = profileSnap.data();
        _educationController.text = data?['education'] ?? '';
        _specializationController.text = data?['specialization'] ?? '';
        _certificationsController.text = data?['certifications'] ?? '';
        _feeController.text = data?['fee']?.toString() ?? '';
        _bioController.text = data?['bio'] ?? '';
        _imageUrl = data?['imageUrl'];
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading data: $e'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveDoctorProfile() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await _firestore.collection('doctor-profiles').doc(doctorId).set({
        'doctorId': doctorId,
        'education': _educationController.text.trim(),
        'specialization': _specializationController.text.trim(),
        'certifications': _certificationsController.text.trim(),
        'fee': double.parse(_feeController.text.trim()),
        'bio': _bioController.text.trim(),
        'imageUrl': _imageUrl ?? '',
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated successfully'),
          backgroundColor: PBMCTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: $e'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _uploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    setState(() => _isImageUploading = true);
    final bytes = await pickedFile.readAsBytes();
    final fileName = '${const Uuid().v4()}.jpg';

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/dnxnnhrag/image/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = 'pbmc_unsigned'
        ..fields['folder'] = 'doctor-profile'
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: fileName),
        );

      final response = await request.send();

      if (response.statusCode == 200) {
        final responseData = await response.stream.bytesToString();
        final jsonData = json.decode(responseData);
        setState(() {
          _imageUrl = jsonData['secure_url'];
          _isImageUploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image updated'),
            backgroundColor: PBMCTheme.successColor,
          ),
        );
      } else {
        throw Exception(
          'Cloudinary upload failed with status ${response.statusCode}',
        );
      }
    } catch (e) {
      setState(() => _isImageUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  void _toggleEdit() {
    if (_isEditing) {
      _saveDoctorProfile();
    }
    setState(() => _isEditing = !_isEditing);
  }

  Future<void> _confirmLogout() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Stack(
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: PBMCTheme.motherDark,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.logout,
                      size: 50,
                      color: PBMCTheme.errorColor,
                    ).animate().shake(),
                    const SizedBox(height: 20),
                    const Text(
                      'Confirm Logout',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Are you sure you want to logout?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 25,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Colors.white70),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(fontSize: 16, color: Colors.white),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await _auth.signOut();
                            if (mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const DSignInScreen(),
                                ),
                                (route) => false,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PBMCTheme.errorColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 25,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Logout',
                            style: TextStyle(fontSize: 16, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileHeader() {
    return MouseRegion(
      onEnter: (_) => setState(() => _isImageHovered = true),
      onExit: (_) => setState(() => _isImageHovered = false),
      child: GestureDetector(
        onTap: _isEditing ? _uploadImage : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          transform: Matrix4.identity()
            ..translate(0.0, _isImageHovered ? -10.0 : 0.0, 0.0),
          curve: Curves.easeInOut,
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      PBMCTheme.motherPrimary,
                      PBMCTheme.motherTextSecondary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _isImageUploading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: PBMCTheme.motherTextPrimary,
                          ),
                        )
                      : _imageUrl != null
                      ? Image.network(
                          _imageUrl!,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value:
                                    loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                    : null,
                                color: PBMCTheme.motherTextPrimary,
                              ),
                            );
                          },
                        )
                      : Icon(
                          Iconsax.profile_circle,
                          size: 60,
                          color: PBMCTheme.motherTextPrimary,
                        ),
                ),
              ).animate().scale(duration: 600.ms).then().shake(),
              if (_isEditing)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: PBMCTheme.motherTextPrimary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Iconsax.camera,
                      color: PBMCTheme.motherPrimary,
                      size: 20,
                    ),
                  ).animate().fadeIn().slideX(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        readOnly: !_isEditing,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 16, color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
          filled: true,
          fillColor: _isEditing
              ? PBMCTheme.motherDark.withOpacity(0.8)
              : PBMCTheme.motherDark.withOpacity(0.6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: PBMCTheme.motherTextSecondary.withOpacity(0.3),
              width: 1,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: PBMCTheme.motherTextSecondary.withOpacity(0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: PBMCTheme.motherTextSecondary,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          suffixIcon: _isEditing
              ? Icon(
                  Iconsax.edit_2,
                  size: 20,
                  color: Colors.white.withOpacity(0.7),
                )
              : null,
        ),
        validator: isRequired
            ? (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter $label';
                }
                return null;
              }
            : null,
      ).animate().fade(duration: 300.ms).slideY(begin: 0.1),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        const SizedBox(height: 20),
        if (_isEditing)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _toggleEdit,
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.motherPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
                shadowColor: PBMCTheme.motherPrimary.withOpacity(0.3),
              ),
              child: Text(
                'Save Changes',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ).animate().fadeIn().slideY(begin: 0.5),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _isEditing
                ? () {
                    _toggleEdit();
                    _loadDoctorData();
                  }
                : _confirmLogout,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: _isEditing
                    ? PBMCTheme.motherTextPrimary.withOpacity(0.7)
                    : PBMCTheme.errorColor,
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _isEditing ? 'Cancel' : 'Logout',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _isEditing
                    ? PBMCTheme.motherTextPrimary.withOpacity(0.7)
                    : PBMCTheme.errorColor,
              ),
            ),
          ).animate().fadeIn().slideY(begin: 0.5),
        ),
      ],
    );
  }

  Widget _buildEditProfileButton() {
    return Positioned(
      top: 20,
      right: 20,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _isEditing
            ? const SizedBox()
            : ElevatedButton(
                key: const ValueKey('edit_button'),
                onPressed: _toggleEdit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.motherPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 3,
                  shadowColor: Colors.black.withOpacity(0.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Iconsax.edit, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Update Profile',
                      style: TextStyle(
                        color: PBMCTheme.motherTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ).animate().slideX(begin: 0.5).fadeIn(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: PBMCTheme.motherPrimary,
                ),
              ).animate().fadeIn()
            : Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          Center(child: _buildProfileHeader()),
                          const SizedBox(height: 20),
                          Text(
                            _nameController.text,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: PBMCTheme.motherTextPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ).animate().fadeIn().slideY(),
                          Text(
                            _emailController.text,
                            style: TextStyle(
                              fontSize: 16,
                              color: PBMCTheme.motherTextPrimary.withOpacity(
                                0.8,
                              ),
                            ),
                            textAlign: TextAlign.center,
                          ).animate().fadeIn().slideY(),
                          const SizedBox(height: 30),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Professional Information',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.motherTextPrimary,
                              ),
                            ),
                          ).animate().fadeIn().slideX(begin: -0.1),
                          Divider(
                            height: 30,
                            color: PBMCTheme.motherTextSecondary.withOpacity(
                              0.3,
                            ),
                          ),
                          _buildEditableField(
                            controller: _educationController,
                            label: 'Education',
                            maxLines: 2,
                          ),
                          _buildEditableField(
                            controller: _specializationController,
                            label: 'Specialization',
                          ),
                          _buildEditableField(
                            controller: _certificationsController,
                            label: 'Certifications',
                            maxLines: 2,
                          ),
                          _buildEditableField(
                            controller: _feeController,
                            label: 'Consultation Fee (PKR)',
                          ),
                          const SizedBox(height: 20),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'About Me',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.motherTextPrimary,
                              ),
                            ),
                          ).animate().fadeIn().slideX(begin: -0.1),
                          const SizedBox(height: 10),
                          _buildEditableField(
                            controller: _bioController,
                            label: 'Tell us about your experience and approach',
                            maxLines: 4,
                          ),
                          _buildActionButtons(),
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                  _buildEditProfileButton(),
                ],
              ),
      ),
    );
  }
}
