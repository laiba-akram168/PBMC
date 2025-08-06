import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:async';
import 'dart:io' show InternetAddress, SocketException;
import '../../Navigation/caretakerNavbar.dart';
import 'login.dart';

class CaretakerSignUpScreen extends StatefulWidget {
  const CaretakerSignUpScreen({super.key});

  @override
  State<CaretakerSignUpScreen> createState() => _CaretakerSignUpScreenState();
}

class _CaretakerSignUpScreenState extends State<CaretakerSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isAgreed = false;
  bool _isLoading = false;
  File? _idProofFile;
  String? _fileName;

  // Form controllers
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      print('Attempting to pick image from gallery');
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        print('Image selected: ${image.path}');
        setState(() {
          _idProofFile = File(image.path);
          _fileName = image.name;
        });
      } else {
        print('No image selected');
      }
    } catch (e) {
      print('Image picker error: $e');
      _showErrorSnackbar('Failed to select image: ${e.toString()}');
    }
  }

  Future<bool> _checkInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      if (result.isEmpty || result[0].rawAddress.isEmpty) {
        return false;
      }
      return true;
    } on SocketException catch (_) {
      return false;
    }
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) {
      print('Form validation failed');
      return;
    }
    if (!_isAgreed) {
      _showErrorSnackbar('Please agree to privacy policy');
      return;
    }
    if (_idProofFile == null) {
      _showErrorSnackbar('Please upload your ID proof');
      return;
    }

    // Check internet connection
    final hasConnection = await _checkInternetConnection();
    if (!hasConnection) {
      _showErrorSnackbar('No internet connection. Please check your network.');
      return;
    }

    setState(() => _isLoading = true);
    print('Sign up process started');

    try {
      // 1. Check if email exists in Firestore with a different role
      print('Checking email existence in Firestore: '
          '${_emailController.text.trim()}');
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: _emailController.text.trim())
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final existingUser = querySnapshot.docs.first.data();
        final existingRole = existingUser['userType'];
        print('Existing user found with role: $existingRole');

        if (existingRole != 'caretaker') {
          _showErrorSnackbar('This email is already registered as a $existingRole.');
          setState(() => _isLoading = false);
          return;
        }
      }

      // 2. Create user with Firebase Auth
      print('Creating Firebase Auth user with email: ${_emailController.text.trim()}');
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        print('User created successfully with UID: ${userCredential.user!.uid}');

        // 3. Upload ID to Supabase
        final fileExt = _fileName?.split('.').last ?? 'jpg';
        final filePath = 'caretaker_id_proofs/${userCredential.user!.uid}/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        print('Uploading ID proof to Supabase at path: $filePath');

        try {
          await _supabase.storage
              .from('caretaker-documents')
              .upload(filePath, _idProofFile!);
          print('Supabase upload successful');
        } catch (e) {
          print('Supabase upload failed: $e');
          // Delete the user if upload fails
          await userCredential.user?.delete();
          rethrow;
        }

        final String idProofUrl = _supabase.storage
            .from('caretaker-documents')
            .getPublicUrl(filePath);
        print('ID proof URL: $idProofUrl');

        // 4. Save user in Firestore 'users' collection
        final userData = {
          'firstName': _firstNameController.text.trim(),
          'lastName': _lastNameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'userType': 'caretaker',
          'createdAt': FieldValue.serverTimestamp(),
          'uid': userCredential.user!.uid,
        };
        print('Saving user data to Firestore: $userData');

        await _firestore.collection('users').doc(userCredential.user!.uid).set(userData);
        print('User data saved successfully');

        // 5. Save caretaker profile
        final caretakerData = {
          'name': '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'experience': _experienceController.text.trim(),
          'id_proof_url': idProofUrl,
          'userId': userCredential.user!.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'profileCompleted': false,
          'verified': false,
        };
        print('Saving caretaker data to Firestore: $caretakerData');

        await _firestore.collection('caretakers').doc(userCredential.user!.uid).set(caretakerData);
        print('Caretaker data saved successfully');

        if (mounted) {
          print('Navigating to sign in screen');
          try {
            await Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => CaretakerNavBar(),
              ),
            );
          } catch (e) {
            print('Navigation error: $e');
            _showErrorSnackbar('Account created but navigation failed. '
                'Please sign in manually.');
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Error: ${e.code} - ${e.message}');
      String errorMessage;
      switch (e.code) {
        case 'weak-password':
          errorMessage = 'Password should be at least 6 characters';
          break;
        case 'email-already-in-use':
          errorMessage = 'Account already exists for this email';
          break;
        case 'invalid-email':
          errorMessage = 'Please enter a valid email address';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Email/password accounts are not enabled';
          break;
        default:
          errorMessage = 'Authentication failed: ${e.message}';
      }
      _showErrorSnackbar(errorMessage);
    } on FirebaseException catch (e) {
      print('Firestore Error: ${e.code} - ${e.message}');
      _showErrorSnackbar('Database error: ${e.message ?? 'Please try again'}');
    } on StorageException catch (e) {
      print('Supabase Storage Error: ${e.message}');
      _showErrorSnackbar('Document upload failed: ${e.message}');
    } catch (e, stackTrace) {
      print('Unexpected Error: $e');
      print('Stack Trace: $stackTrace');
      _showErrorSnackbar('Signup failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      print('Sign up process completed');
    }
  }

  void _showErrorSnackbar(String message) {
    print('Showing error snackbar: $message');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.primaryColor,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 32, left: 24, right: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Join as a Caretaker",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFFFFFFFF),
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Create your professional account to start helping others",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFFFFFFFF),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Name Fields
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextFormField(
                            "First Name",
                            controller: _firstNameController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your first name';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextFormField(
                            "Last Name",
                            controller: _lastNameController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your last name';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Email Field
                    _buildTextFormField(
                      "Email Address",
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Phone Field
                    _buildTextFormField(
                      "Phone Number",
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your phone number';
                        }
                        if (value.length < 10) {
                          return 'Phone number must be at least 10 digits';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Password Fields
                    _buildPasswordFormField(
                      "Password",
                      _hidePassword,
                      _passwordController,
                          () => setState(() => _hidePassword = !_hidePassword),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a password';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildPasswordFormField(
                      "Confirm Password",
                      _hideConfirmPassword,
                      _confirmPasswordController,
                          () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Experience Field
                    _buildTextFormField(
                      "Years of Experience",
                      controller: _experienceController,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your experience';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // ID Proof Upload
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "ID Proof Document",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFFFFFFF),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDF2F7),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.upload_file,
                                    color: Color(0xFF51395E),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    _fileName ?? "Upload ID proof (JPG, PNG, PDF)",
                                    style: GoogleFonts.poppins(
                                      color: _fileName != null
                                          ? const Color(0xFF51395E)
                                          : const Color(0xFFA0AEC0),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (_fileName != null)
                                  const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF48BB78),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (_fileName == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              "Upload a clear photo of your government-issued ID",
                              style: GoogleFonts.poppins(
                                color: const Color(0xFFFFFFFF),
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Terms Checkbox
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              unselectedWidgetColor: Colors.white,
                            ),
                            child: Checkbox(
                              value: _isAgreed,
                              onChanged: (value) => setState(() => _isAgreed = value ?? false),
                              activeColor: const Color(0xFF51395E),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              side: const BorderSide(color: Colors.white),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: RichText(
                              text: TextSpan(
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFFFFFFFF),
                                  fontSize: 14,
                                ),
                                children: [
                                  const TextSpan(text: 'By creating an account, you agree to our '),
                                  TextSpan(
                                    text: 'Terms of Service',
                                    style: const TextStyle(
                                      color: Color(0xFFFFFFFF),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        // Navigate to terms screen
                                      },
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: const TextStyle(
                                      color: Color(0xFF51395E),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        // Navigate to privacy policy screen
                                      },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Sign Up Button
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.primaryColor,
                          side: const BorderSide(
                            color: Color(0xFFFFFFFF),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                          shadowColor: Colors.transparent,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Color(0xFFFFFFFF),
                          ),
                        )
                            : Text(
                          "Create Professional Account",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFFFFFFF),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Divider
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(
                            color: Color(0xFFE2E8F0),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "Already have an account?",
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFFFFFFF),
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(
                            color: Color(0xFFE2E8F0),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Sign In Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const CSignInScreen()),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFFFFFFFF),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          "Sign In",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFFFFFFF),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField(String label, {
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: const Color(0xFFFFFFFF),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.poppins(
            color: const Color(0xFF0E0E0E),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF51395E),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE53E3E),
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE53E3E),
                width: 1.5,
              ),
            ),
            errorStyle: GoogleFonts.poppins(
              color: const Color(0xFFE53E3E),
              fontSize: 12,
            ),
            suffixIcon: suffixIcon,
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildPasswordFormField(
      String label,
      bool obscureText,
      TextEditingController controller,
      VoidCallback onToggleVisibility, {
        String? Function(String?)? validator,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: const Color(0xFFFFFFFF),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          style: GoogleFonts.poppins(
            color: const Color(0xFF0E0E0E),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF51395E),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE53E3E),
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE53E3E),
                width: 1.5,
              ),
            ),
            errorStyle: GoogleFonts.poppins(
              color: const Color(0xFFE53E3E),
              fontSize: 12,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: const Color(0xFF51395E),
              ),
              onPressed: onToggleVisibility,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }
}