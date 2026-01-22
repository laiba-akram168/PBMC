import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/caretaker_model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import '../../Navigation/caretakerNavbar.dart';
import 'login.dart';

class CaretakerSignUpScreen extends StatefulWidget {
  const CaretakerSignUpScreen({super.key});

  @override
  State<CaretakerSignUpScreen> createState() => _CaretakerSignUpScreenState();
}

class _CaretakerSignUpScreenState extends State<CaretakerSignUpScreen> {
  String? _availabilityError;
  // Step control
  int _currentStep = 0;
  bool _isLoading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isAgreed = false;

  // --- Form Keys ---
  final _formKeyStep1 = GlobalKey<FormState>();
  final _formKeyStep2 = GlobalKey<FormState>();

  // --- Step 1 Controllers ---
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  Uint8List? _idProofImageBytes;
  String? _idProofImageName;
  TimeOfDay? _availableFrom;
  TimeOfDay? _availableTo;
  AvailabilityType _availabilityType = AvailabilityType.flexible;
  final TextEditingController _initialAmountController =
      TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // --- Validators ---
  final _emailReg = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  final _pwdReg = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$');

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _experienceController.dispose();
    _initialAmountController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickIdProofImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // Request file data
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        Uint8List? imageBytes;

        // Try to get bytes from result first
        if (file.bytes != null) {
          imageBytes = file.bytes;
          print(
            '✅ Got image bytes from picker: ${file.name} (${imageBytes?.length} bytes)',
          );
        }
        // If bytes are null but we have a path (desktop/web), read from file
        else if (file.path != null && file.path!.isNotEmpty) {
          try {
            final fileObj = File(file.path!);
            imageBytes = await fileObj.readAsBytes();
            print(
              '✅ Read image from file path: ${file.name} (${imageBytes.length} bytes)',
            );
          } catch (e) {
            print('❌ Failed to read file from path: $e');
            _showErrorSnackbar('Failed to read file. Please try again.');
            return;
          }
        } else {
          print('❌ No bytes or path available for file: ${file.name}');
          _showErrorSnackbar('Failed to read file. Please try again.');
          return;
        }

        // Update UI with the image
        if (imageBytes != null && imageBytes.isNotEmpty) {
          setState(() {
            _idProofImageBytes = imageBytes;
            _idProofImageName = file.name;
          });
          print('✅ Image updated in UI: ${file.name}');
        }
      } else {
        print('📁 File picker cancelled or no file selected');
      }
    } catch (e) {
      _showErrorSnackbar('Error selecting file: $e');
      print('❌ Error in _pickIdProofImage: $e');
    }
  }

  Future<String?> _uploadImageToCloudinary(
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      final cloudName = 'dnxnnhrag';
      final uploadUrl =
          'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

      print(
        '📤 Uploading image to Cloudinary: $fileName (${imageBytes.length} bytes)',
      );

      final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      request.fields['upload_preset'] = 'pbmc_unsigned';
      request.files.add(
        http.MultipartFile.fromBytes('file', imageBytes, filename: fileName),
      );

      final response = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          print('❌ Cloudinary upload timeout');
          throw Exception('Upload timeout - please check your connection');
        },
      );

      if (response.statusCode == 200) {
        final respStr = await response.stream.bytesToString();
        final data = json.decode(respStr);
        final url = data['secure_url'] as String?;
        print('✅ Image uploaded successfully: $url');
        return url;
      } else {
        final errorStr = await response.stream.bytesToString();
        print('❌ Upload failed with status ${response.statusCode}: $errorStr');
        return null;
      }
    } catch (e) {
      print('❌ Error uploading to Cloudinary: $e');
      return null;
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _submitRegistration() async {
    setState(() {
      _availabilityError = null;
    });
    // Validate both forms
    final validStep1 = _formKeyStep1.currentState?.validate() ?? false;
    final validStep2 = _formKeyStep2.currentState?.validate() ?? false;
    if (!validStep1 || !validStep2) {
      _showErrorSnackbar(
        'Please fill all required fields (form validation failed).',
      );
      return;
    }
    if (_availableFrom == null || _availableTo == null) {
      setState(() {
        _availabilityError = 'Please select both available from and to times.';
      });
      _showErrorSnackbar('Please select both available from and to times.');
      return;
    }
    if (!_isAgreed) {
      _showErrorSnackbar('Please agree to privacy policy');
      return;
    }

    // Validate ID proof document is uploaded
    if (_idProofImageBytes == null || _idProofImageName == null) {
      _showErrorSnackbar('Please upload your ID proof document.');
      return;
    }

    final email = _emailController.text.trim();
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    final pass = _passwordController.text;
    final expStr = _experienceController.text.trim();
    final availableFrom = _availableFrom!.format(context);
    final availableTo = _availableTo!.format(context);
    final initialAmount = _initialAmountController.text.trim();
    final location = _locationController.text.trim();

    // Extra null/empty checks for critical fields, with detailed error reporting
    if (email.isEmpty) {
      _showErrorSnackbar('Email is required.');
      return;
    }
    if (first.isEmpty) {
      _showErrorSnackbar('First name is required.');
      return;
    }
    if (last.isEmpty) {
      _showErrorSnackbar('Last name is required.');
      return;
    }
    if (pass.isEmpty) {
      _showErrorSnackbar('Password is required.');
      return;
    }
    if (expStr.isEmpty) {
      _showErrorSnackbar('Experience is required.');
      return;
    }
    // if (initialAmount.isEmpty) {
    //   _showErrorSnackbar('Initial amount is required.');
    //   return;
    // }
    if (location.isEmpty) {
      _showErrorSnackbar('Location is required.');
      return;
    }
    int? experienceInt = int.tryParse(expStr);
    if (experienceInt == null) {
      _showErrorSnackbar('Please enter a valid number for experience.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      // Check if email already exists
      final querySnapshot = await _firestore
          .collection('caretaker_registration')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (querySnapshot.docs.isNotEmpty) {
        final existingUser = querySnapshot.docs.first.data();
        final existingRole = existingUser['userType'];
        if (existingRole != 'caretaker') {
          _showErrorSnackbar(
            'This email is already registered as a $existingRole.',
          );
          setState(() => _isLoading = false);
          return;
        }
      }

      // Upload ID proof document to Cloudinary
      print('📤 Uploading ID proof document to Cloudinary...');
      final verificationDocUrl = await _uploadImageToCloudinary(
        _idProofImageBytes!,
        _idProofImageName!,
      );

      if (verificationDocUrl == null || verificationDocUrl.isEmpty) {
        _showErrorSnackbar(
          'Failed to upload ID proof document. Please try again.',
        );
        setState(() => _isLoading = false);
        return;
      }

      print('✅ Document uploaded successfully: $verificationDocUrl');

      // Create Firebase Auth user
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );

      // Save directly to caretaker_registration
      final registrationData = {
        'firstName': first,
        'lastName': last,
        'email': email,
        'experience': experienceInt,
        'availability': {'from': availableFrom, 'to': availableTo},
        'availabilityType': _availabilityType.name,
        'location': location,
        'verificationDocUrl': verificationDocUrl,
        'userType': 'caretaker',
        'userId': userCredential.user!.uid,
        'isApproved': false,
        'approvalStatus': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      };

      print('💾 Saving caretaker registration data:');
      print('   firstName: $first');
      print('   lastName: $last');
      print('   email: $email');
      print('   userId: ${userCredential.user!.uid}');
      print('   verificationDocUrl: $verificationDocUrl');
      print('   isApproved: false (pending admin approval)');

      await _firestore
          .collection('caretaker_registration')
          .doc(userCredential.user!.uid)
          .set(registrationData);

      print('✅ Caretaker registered successfully to Firestore');

      // Show success message
      _showSuccessSnackbar('Registration submitted! Awaiting admin approval.');

      if (!mounted) return;
      // Navigate back to login screen
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CSignInScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'weak-password':
          errorMessage =
              'Password should be at least 8 chars incl. upper/lower/digit';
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
    } catch (e) {
      _showErrorSnackbar('Signup failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.light(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F9F4),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF0F9F4), Color(0xFFE1F5E8)],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Text(
                  "Create Account",
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF2C4A3E),
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Join our community today",
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF2C4A3E),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 32),

                // Card container for form
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 6,
                  color: Color(0xFFF0F9F4),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Theme(
                      data: ThemeData(
                        inputDecorationTheme: const InputDecorationTheme(
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide: BorderSide(color: Color(0xFFF0F9F4)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide: BorderSide(color: Color(0xFFF0F9F4)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide: BorderSide(
                              color: Color(0xFFF0F9F4),
                              width: 2,
                            ),
                          ),
                          labelStyle: TextStyle(color: Color(0xFF2C4A3E)),
                          hintStyle: TextStyle(color: Color(0xFF2C4A3E)),
                        ),
                        textTheme:
                            GoogleFonts.poppinsTextTheme(
                              Theme.of(context).textTheme,
                            ).copyWith(
                              bodyLarge: const TextStyle(
                                color: Color(0xFF2C4A3E),
                              ),
                              bodyMedium: const TextStyle(
                                color: Color(0xFF2C4A3E),
                              ),
                            ),
                      ),
                      child: IndexedStack(
                        index: _currentStep,
                        children: [_buildStep1(), _buildStep2()],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Action buttons
                Row(
                  children: [
                    if (_currentStep == 1)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => setState(() => _currentStep = 0),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: const Color(0xFF2C4A3E),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            'Back',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF2C4A3E),
                            ),
                          ),
                        ),
                      ),
                    if (_currentStep == 1) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (_currentStep == 0) {
                                  if (_formKeyStep1.currentState!.validate()) {
                                    setState(() => _currentStep = 1);
                                  }
                                } else {
                                  _submitRegistration();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(
                            color: Colors.white,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _currentStep == 0
                                    ? 'Next'
                                    : 'Submit for Verification',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Already have an account? ",
                      style: TextStyle(color: const Color(0xFF2C4A3E)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CSignInScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        "Sign In",
                        style: TextStyle(color: const Color(0xFF2C4A3E)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // (removed _buildStepIndicator; header uses compact typography now)

  Widget _buildStep1() {
    return Form(
      key: _formKeyStep1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildTextFormField(
                  "First Name",
                  controller: _firstNameController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your first name';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextFormField(
                  "Last Name",
                  controller: _lastNameController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your last name';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTextFormField(
            "Email",
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your email';
              }
              if (!_emailReg.hasMatch(value.trim())) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _buildPasswordFormField(
            "Password",
            _hidePassword,
            _passwordController,
            () => setState(() => _hidePassword = !_hidePassword),
            validator: (value) {
              final v = value ?? '';
              if (v.isEmpty) return 'Please enter a password';
              if (!_pwdReg.hasMatch(v)) {
                return 'Min 8 chars incl. upper, lower & digit';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _buildPasswordFormField(
            "Confirm Password",
            _hideConfirmPassword,
            _confirmPasswordController,
            () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
            validator: (value) {
              if ((value ?? '') != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _buildTextFormField(
            "Experience (years)",
            controller: _experienceController,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your experience';
              }
              if (int.tryParse(value) == null) {
                return 'Please enter a valid number';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Form(
      key: _formKeyStep2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ID proof picker
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ID Proof Document',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF0E0E0E),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickIdProofImage,
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: _idProofImageBytes != null
                          ? Image.memory(
                              _idProofImageBytes!,
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.cloud_upload,
                                  color: Colors.grey[500],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Upload',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _idProofImageName ?? 'No file selected',
                      style: GoogleFonts.poppins(
                        color: Colors.grey[800],
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Availability Type',
            style: GoogleFonts.poppins(
              color: const Color(0xFF0E0E0E),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<AvailabilityType>(
                value: _availabilityType,
                isExpanded: true,
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: PBMCTheme.caretakerPrimary,
                ),
                style: GoogleFonts.poppins(
                  color: const Color(0xFF0E0E0E),
                  fontSize: 14,
                ),
                items: AvailabilityType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.displayName),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _availabilityType = value);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Availability (Service Hours)',
            style: GoogleFonts.poppins(
              color: const Color(0xFF0E0E0E),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime:
                          _availableFrom ?? TimeOfDay(hour: 9, minute: 0),
                    );
                    if (picked != null) {
                      setState(() => _availableFrom = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFE2E8F0), width: 1.5),
                    ),
                    child: Text(
                      _availableFrom != null
                          ? _availableFrom!.format(context)
                          : 'From',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF0E0E0E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime:
                          _availableTo ?? TimeOfDay(hour: 17, minute: 0),
                    );
                    if (picked != null) {
                      setState(() => _availableTo = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFE2E8F0), width: 1.5),
                    ),
                    child: Text(
                      _availableTo != null
                          ? _availableTo!.format(context)
                          : 'To',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF0E0E0E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_availabilityError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _availabilityError!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ),
          const SizedBox(height: 12),
          // _buildTextFormField(
          //   "Initial Amount",
          //   controller: _initialAmountController,
          //   keyboardType: TextInputType.number,
          //   validator: (value) {
          //     if (value == null || value.trim().isEmpty) {
          //       return 'Please enter initial amount';
          //     }
          //     if (double.tryParse(value) == null) {
          //       return 'Please enter a valid number';
          //     }
          //     return null;
          //   },
          // ),
          const SizedBox(height: 12),
          _buildTextFormField(
            "Location",
            controller: _locationController,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your location';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(unselectedWidgetColor: Colors.black54),
                child: Checkbox(
                  value: _isAgreed,
                  onChanged: (value) =>
                      setState(() => _isAgreed = value ?? false),
                  activeColor: Color(0xFFF0F9F4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  side: const BorderSide(color: Colors.black26),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF0E0E0E),
                        fontSize: 13,
                      ),
                      children: [
                        const TextSpan(
                          text: 'By creating an account, you agree to our ',
                        ),
                        TextSpan(
                          text: 'Terms of Service',
                          style: const TextStyle(
                            color: const Color(0xFF2C4A3E),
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
                            color: const Color(0xFF2C4A3E),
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
        ],
      ),
    );
  }

  Widget _buildTextFormField(
    String label, {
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
            color: const Color(0xFF2C4A3E),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.poppins(
            color: const Color(0xFF2C4A3E),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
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
            color: const Color(0xFF2C4A3E),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          style: GoogleFonts.poppins(
            color: const Color(0xFF2C4A3E),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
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
                color: Color(0xFFF0F9F4),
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
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: const Color(0xFFF0F9F4),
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
