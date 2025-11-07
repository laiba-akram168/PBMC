import 'dart:typed_data';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/Screens/Navigation/doctorNavBar.dart';
import 'package:pbmc/Screens/Navigation/p_docNavbar.dart';
import 'package:uuid/uuid.dart';
import '../../../../constants/pbmc_theme.dart';
import 'login.dart';

class SpecialistRegistrationScreen extends StatefulWidget {
  const SpecialistRegistrationScreen({super.key});

  @override
  State<SpecialistRegistrationScreen> createState() =>
      _SpecialistRegistrationScreenState();
}

class _SpecialistRegistrationScreenState
    extends State<SpecialistRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  bool agreedToTerms = false;
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  bool _isLoading = false;
  String? _selectedSpecialty;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _experienceController = TextEditingController();

  Uint8List? fileBytes;
  String? _fileName;

  // Cloudinary
  static const String _cloudName = 'dnxnnhrag';
  static const String _unsignedPreset = 'pbmc_unsigned';

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.first;
        if (pickedFile.bytes != null) {
          setState(() {
            fileBytes = pickedFile.bytes;
            _fileName = pickedFile.name;
          });
        } else {
          _showSnackBar("Invalid file selected.");
        }
      }
    } catch (e) {
      _showSnackBar("Failed to pick file: $e");
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill all required fields'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedSpecialty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select your specialty'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please accept the terms and conditions'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (fileBytes == null || _fileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please upload your certification file'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1) Create Firebase account
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
      final user = credential.user;
      if (user == null) throw Exception('Signup failed');

      // 2) Send email verification
      await user.sendEmailVerification();

      // 3) Prepare file name (same style as recovery plan)
      final uuid = const Uuid().v4();
      final safeFileName = 'cert_${uuid}_$_fileName';

      // Show loading dialog (same UI as recovery plan)
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: PBMCTheme.cardColor,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PBMCTheme.primaryColor),
              const SizedBox(height: 20),
              const Text(
                'Uploading file...',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );

      // 4) ✅ Cloudinary Upload (raw type for any file)
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/raw/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _unsignedPreset
        ..fields['folder'] = 'doctor-certificate'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes!,
            filename: safeFileName,
          ),
        );

      final uploadResponse = await request.send();

      if (uploadResponse.statusCode != 200) {
        Navigator.of(context).pop(); // Close loading
        final errorBody = await uploadResponse.stream.bytesToString();
        throw Exception('Cloudinary upload failed: $errorBody');
      }

      final responseData = await uploadResponse.stream.bytesToString();
      final jsonData = json.decode(responseData) as Map<String, dynamic>;
      final certificateUrl = jsonData['secure_url'] as String?;

      if (certificateUrl == null || certificateUrl.isEmpty) {
        Navigator.of(context).pop();
        throw Exception('Upload succeeded but secure_url missing.');
      }

      // 5) Save profile to Firestore
      await FirebaseFirestore.instance.collection('Doctors').doc(user.uid).set({
        'uid': user.uid,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'experience': _experienceController.text.trim(),
        'specialty': _selectedSpecialty,
        'certificateUrl': certificateUrl,
        'role': 'doctor',
        'isVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'certificateFileName': _fileName,
        'certificateFileSize': fileBytes?.lengthInBytes,
      });

      Navigator.of(context).pop(); // close loading

      // ✅ Success Snackbar (same fancy style)
      final successSnackBar = SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                PBMCTheme.successColor.withOpacity(0.95),
                PBMCTheme.successColor.withOpacity(0.85),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 15,
                spreadRadius: 3,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Registration Successful!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Verification email sent. Please verify to continue.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close,
                  color: Colors.white.withOpacity(0.8),
                  size: 20,
                ),
                onPressed: () =>
                    ScaffoldMessenger.of(context).hideCurrentSnackBar(),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height * 0.15,
          left: 20,
          right: 20,
        ),
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
      );

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(successSnackBar);

      // Clear form
      _formKey.currentState!.reset();
      setState(() {
        _selectedSpecialty = null;
        agreedToTerms = false;
        fileBytes = null;
        _fileName = null;
      });

      // 🚫 DO NOT navigate yet — wait for email verification
      _showEmailVerificationDialog(user);
    } catch (e) {
      // Ensure any loading dialog is closed
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Signup/Upload failed: $e'),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToHomeForSpecialty(String specialty) {
    if (specialty.toLowerCase() == 'psychiatrist') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => pDoctorNavBar(),
        ), // your psychiatrist navbar
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DoctorNavBar()),
      );
    }
  }

  Future<void> _checkAndProceedAfterVerification() async {
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final refreshed = FirebaseAuth.instance.currentUser;

      if (refreshed != null && refreshed.emailVerified) {
        if (!mounted) return;

        // Close the verification dialog if it’s open
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        // Pull specialty from Firestore (you saved it during signup)
        final doc = await FirebaseFirestore.instance
            .collection('Doctors')
            .doc(refreshed.uid)
            .get();

        final specialty = (doc.data()?['specialty'] ?? '').toString();

        if (specialty.isEmpty) {
          _showSnackBar('No specialty found. Taking you to the default home.');
          _goToHomeForSpecialty('Nutritionist');
        } else {
          _goToHomeForSpecialty(specialty);
        }
      } else {
        _showSnackBar('Email not verified yet. Please check your inbox.');
      }
    } catch (e) {
      _showSnackBar('Could not verify status: $e');
    }
  }

  void _showEmailVerificationDialog(User user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: PBMCTheme.cardColor,
        title: const Text(
          'Verify your email',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'We sent a verification link to ${user.email}.\n\n'
          'Open your email, click the link, then tap “I’ve verified, continue”.',
          style: const TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await user.sendEmailVerification();
                _showSnackBar('Verification email re-sent.');
              } catch (e) {
                _showSnackBar('Failed to resend email: $e');
              }
            },
            child: Text(
              'Resend email',
              style: TextStyle(
                color: PBMCTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _checkAndProceedAfterVerification,
            child: const Text('I’ve verified, continue'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.deepPurple,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: PBMCTheme.buildBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 32),
                  _buildSpecialtySelector(),
                  const SizedBox(height: 20),
                  _buildTextFormField('Full Name', controller: _nameController),
                  _buildTextFormField(
                    'Email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  _buildTextFormField(
                    'Phone Number',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                  ),
                  _buildPasswordField(
                    'Password',
                    controller: _passwordController,
                    isVisible: _passwordVisible,
                    onToggle: () =>
                        setState(() => _passwordVisible = !_passwordVisible),
                  ),
                  _buildPasswordField(
                    'Confirm Password',
                    controller: _confirmPasswordController,
                    isVisible: _confirmPasswordVisible,
                    onToggle: () => setState(
                      () => _confirmPasswordVisible = !_confirmPasswordVisible,
                    ),
                  ),
                  _buildTextFormField(
                    'Years of Experience',
                    controller: _experienceController,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  _buildFileUploadField(),
                  const SizedBox(height: 20),
                  _buildTermsCheckbox(),
                  const SizedBox(height: 30),
                  _buildSubmitButton(),
                  const SizedBox(height: 20),
                  _buildLoginLink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Join as a Specialist',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: PBMCTheme.accentColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Create your professional account',
          style: TextStyle(
            fontSize: 16,
            color: PBMCTheme.accentColor.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialtySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'I am a',
          style: TextStyle(
            color: PBMCTheme.accentColor,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildSpecialtyCard(
                'Nutritionist',
                Icons.restaurant,
                _selectedSpecialty == 'Nutritionist',
                () => setState(() => _selectedSpecialty = 'Nutritionist'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSpecialtyCard(
                'Psychiatrist',
                Icons.psychology,
                _selectedSpecialty == 'Psychiatrist',
                () => setState(() => _selectedSpecialty = 'Psychiatrist'),
              ),
            ),
          ],
        ),
        if (_selectedSpecialty == null)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              'Please select your specialty',
              style: TextStyle(color: PBMCTheme.errorColor, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildSpecialtyCard(
    String title,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? PBMCTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? PBMCTheme.primaryColor
                : PBMCTheme.secondaryColor,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected
                  ? PBMCTheme.accentColor
                  : PBMCTheme.secondaryColor,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? PBMCTheme.accentColor
                    : PBMCTheme.secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextFormField(
    String label, {
    required TextEditingController controller,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.accentColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.accentColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: PBMCTheme.secondaryColor.withOpacity(0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: PBMCTheme.primaryColor),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Required';
              if (label == 'Email' &&
                  !RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value)) {
                return 'Invalid email';
              }
              if (label == 'Phone Number' && value.length < 10)
                return 'At least 10 digits';
              if (label == 'Years of Experience' && int.tryParse(value) == null)
                return 'Enter a number';
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField(
    String label, {
    required TextEditingController controller,
    required bool isVisible,
    required VoidCallback onToggle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.accentColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            obscureText: !isVisible,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.accentColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: PBMCTheme.secondaryColor.withOpacity(0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: PBMCTheme.primaryColor),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  isVisible ? Icons.visibility : Icons.visibility_off,
                  color: PBMCTheme.primaryColor,
                ),
                onPressed: onToggle,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Required';
              if (label == 'Password' && value.length < 8)
                return 'Min 8 characters';
              if (label == 'Confirm Password' &&
                  value != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFileUploadField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Professional Certification',
          style: TextStyle(
            color: PBMCTheme.accentColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickFile,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PBMCTheme.accentColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: PBMCTheme.secondaryColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.upload_file, color: PBMCTheme.primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _fileName ?? 'Upload your certification (PDF, JPG, PNG)',
                    style: TextStyle(
                      color: _fileName != null
                          ? Colors.black
                          : PBMCTheme.cardColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_fileName != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.check_circle, color: PBMCTheme.successColor, size: 16),
              const SizedBox(width: 8),
              Text(
                _fileName!,
                style: TextStyle(
                  color: PBMCTheme.accentColor.withOpacity(0.7),
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Theme(
          data: Theme.of(context).copyWith(
            unselectedWidgetColor: PBMCTheme.accentColor.withOpacity(0.7),
          ),
          child: Checkbox(
            value: agreedToTerms,
            onChanged: (val) => setState(() => agreedToTerms = val ?? false),
            activeColor: PBMCTheme.primaryColor,
            checkColor: PBMCTheme.accentColor,
          ),
        ),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(color: PBMCTheme.accentColor.withOpacity(0.8)),
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                  text: 'Terms & Conditions',
                  style: TextStyle(
                    color: PBMCTheme.primaryColor,
                    decoration: TextDecoration.underline,
                  ),
                  recognizer: TapGestureRecognizer()..onTap = () {},
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  style: TextStyle(
                    color: PBMCTheme.primaryColor,
                    decoration: TextDecoration.underline,
                  ),
                  recognizer: TapGestureRecognizer()..onTap = () {},
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitForm,
        style: ElevatedButton.styleFrom(
          backgroundColor: PBMCTheme.primaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: PBMCTheme.accentColor,
                  strokeWidth: 2,
                ),
              )
            : Text(
                'REGISTRATION',
                style: TextStyle(
                  color: PBMCTheme.accentColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Center(
      child: Text.rich(
        TextSpan(
          text: 'Already have an account? ',
          style: TextStyle(color: PBMCTheme.accentColor.withOpacity(0.7)),
          children: [
            TextSpan(
              text: 'Login',
              style: TextStyle(
                color: PBMCTheme.primaryColor,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const DSignInScreen()),
                ),
            ),
          ],
        ),
      ),
    );
  }
}
