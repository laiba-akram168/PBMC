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
  Uint8List? fileBytes;
  String? _fileName;

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _experienceController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null) {
        setState(() {
          fileBytes = result.files.first.bytes;
          _fileName = result.files.first.name;
        });
        _showSnackBar('File selected: ${result.files.first.name}');
      }
    } catch (e) {
      _showSnackBar('Error selecting file: ${e.toString()}', isError: true);
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;

    final snackBar = SnackBar(
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              PBMCTheme.successColor.withOpacity(0.95),
              PBMCTheme.successColor.withOpacity(0.85),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      duration: Duration(seconds: 4),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

  // Cloudinary
  static const String _cloudName = 'dnxnnhrag';
  static const String _unsignedPreset = 'pbmc_unsigned';

  Future<void> _submitForm() async {
    try {
      if (!_formKey.currentState!.validate()) {
        _showSnackBar('Please fill all required fields', isError: true);
        return;
      }

      if (_selectedSpecialty == null) {
        _showSnackBar('Please select your specialty', isError: true);
        return;
      }

      if (!agreedToTerms) {
        _showSnackBar('Please accept the terms and conditions', isError: true);
        return;
      }

      if (fileBytes == null || _fileName == null) {
        _showSnackBar('Please upload your medical certificate', isError: true);
        return;
      }

      // Set loading state
      setState(() => _isLoading = true);

      // Create user account
      UserCredential credentials;
      try {
        credentials = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: _emailController.text.trim(),
              password: _passwordController.text.trim(),
            );

        if (credentials.user == null) {
          throw Exception('Failed to create user account');
        }
      } on FirebaseAuthException catch (e) {
        String message;
        switch (e.code) {
          case 'email-already-in-use':
            message =
                'This email is already registered. Please use a different email or try logging in.';
            break;
          case 'weak-password':
            message =
                'The password is too weak. Please choose a stronger password.';
            break;
          case 'invalid-email':
            message =
                'The email address is not valid. Please check and try again.';
            break;
          default:
            message = 'Failed to create account: ${e.message}';
        }
        _showSnackBar(message, isError: true);
        return;
      } catch (e) {
        _showSnackBar(
          'An unexpected error occurred. Please try again.',
          isError: true,
        );
        return;
      } finally {
        setState(() => _isLoading = false);
      }

      // Send email verification and proceed with document upload
      try {
        await credentials.user!.sendEmailVerification();
        final uuid = const Uuid().v4();
        final safeFileName = 'cert_${uuid}_$_fileName';

        // Show loading dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: PBMCTheme.cardColor,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Uploading your documents...',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );

        // Upload to Cloudinary
        final uri = Uri.parse(
          'https://api.cloudinary.com/v1_1/$_cloudName/raw/upload',
        );
        final request = http.MultipartRequest('POST', uri)
          ..fields['upload_preset'] = _unsignedPreset
          ..fields['folder'] = 'doctor-certificates'
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              fileBytes!,
              filename: safeFileName,
            ),
          );

        final response = await request.send();
        final responseData = jsonDecode(await response.stream.bytesToString());

        if (response.statusCode != 200 || responseData['secure_url'] == null) {
          Navigator.pop(context); // Close loading dialog
          throw Exception('Failed to upload certificate');
        }

        final certificateUrl = responseData['secure_url'] as String;

        // Save to Firestore using batch write
        try {
          final batch = FirebaseFirestore.instance.batch();
          final userId = credentials.user!.uid;

          // Doctor profile
          batch.set(
            FirebaseFirestore.instance.collection('Doctors').doc(userId),
            {
              'uid': userId,
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'phone': _phoneController.text.trim(),
              'specialty': _selectedSpecialty,
              'experience': _experienceController.text.trim(),
              'certificateUrl': certificateUrl,
              'certificateFileName': _fileName,
              'role': 'doctor',
              'isVerified': false,
              'verificationStatus': 'pending',
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            },
          );

          // Verification request
          batch.set(
            FirebaseFirestore.instance
                .collection('doctor_verifications')
                .doc(userId),
            {
              'doctorId': userId,
              'doctorName': _nameController.text.trim(),
              'doctorEmail': _emailController.text.trim(),
              'specialty': _selectedSpecialty,
              'experience': _experienceController.text.trim(),
              'certificateUrl': certificateUrl,
              'certificateFileName': _fileName,
              'status': 'pending',
              'submittedAt': FieldValue.serverTimestamp(),
              'reviewedAt': null,
              'reviewedBy': null,
              'adminComments': null,
            },
          );

          await batch.commit();

          // Close loading dialog
          Navigator.pop(context);

          // Show success dialog
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              backgroundColor: PBMCTheme.cardColor,
              title: const Text(
                'Registration Successful!',
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Your account has been created and verification is pending. '
                    'Please check your email to verify your account.',
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Your documents will be reviewed by our admin team. '
                    'You will be notified once verified.',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Continue'),
                  onPressed: () {
                    // Navigate to appropriate navbar based on specialty
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            _selectedSpecialty == 'Psychiatrist'
                            ? pDoctorNavBar()
                            : const DoctorNavBar(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          );
        } on FirebaseException catch (e) {
          Navigator.pop(context); // Close loading dialog
          _showSnackBar('Failed to save profile: ${e.message}', isError: true);
          // Clean up by deleting the created auth user
          await credentials.user?.delete();
        } catch (e) {
          Navigator.pop(context); // Close loading dialog
          _showSnackBar('An unexpected error occurred', isError: true);
          // Clean up by deleting the created auth user
          await credentials.user?.delete();
        }
      } catch (e) {
        _showSnackBar(
          'Failed to complete registration: ${e.toString()}',
          isError: true,
        );
        // Clean up created user if it exists
        await credentials.user?.delete();
      }
      return;
    } on Exception catch (e) {
      _showSnackBar('Error: ${e.toString()}', isError: true);
    } finally {
      setState(() => _isLoading = false);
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
