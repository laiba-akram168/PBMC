import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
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
  Uint8List? _profileImageBytes;
  String? _profileImageName;

  // --- Step 2 Controllers ---
  Uint8List? _idProofImageBytes;
  String? _idProofImageName;
  TimeOfDay? _availableFrom;
  TimeOfDay? _availableTo;
  final TextEditingController _initialAmountController =
      TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // --- Validators ---
  final _emailReg = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[A-Za-z]{2,}$');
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

  Future<void> _pickProfileImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _profileImageBytes = result.files.single.bytes;
        _profileImageName = result.files.single.name;
      });
      print(
        'Profile image selected: name=${result.files.single.name}, bytes=${result.files.single.bytes?.length}',
      );
    } else {
      print('Profile image NOT selected');
    }
  }

  Future<void> _pickIdProofImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _idProofImageBytes = result.files.single.bytes;
        _idProofImageName = result.files.single.name;
      });
      print(
        'ID proof image selected: name=${result.files.single.name}, bytes=${result.files.single.bytes?.length}',
      );
    } else {
      print('ID proof image NOT selected');
    }
  }

  Future<String?> _uploadImageToCloudinary(
    Uint8List imageBytes,
    String fileName,
  ) async {
    final cloudName = 'dnxnnhrag';
    final uploadUrl = 'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
    final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
    request.fields['upload_preset'] = 'pbmc_unsigned';
    request.files.add(
      http.MultipartFile.fromBytes('file', imageBytes, filename: fileName),
    );
    final response = await request.send();
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      final data = json.decode(respStr);
      return data['secure_url'] as String?;
    } else {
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
    if (initialAmount.isEmpty) {
      _showErrorSnackbar('Initial amount is required.');
      return;
    }
    if (location.isEmpty) {
      _showErrorSnackbar('Location is required.');
      return;
    }
    int? experienceInt = int.tryParse(expStr);
    if (experienceInt == null) {
      _showErrorSnackbar('Please enter a valid number for experience.');
      return;
    }
    if (_profileImageBytes == null || _profileImageName == null) {
      print(
        'DEBUG: _profileImageBytes=$_profileImageBytes, _profileImageName=$_profileImageName',
      );
      _showErrorSnackbar('Please select a profile image.');
      return;
    }
    if (_idProofImageBytes == null || _idProofImageName == null) {
      print(
        'DEBUG: _idProofImageBytes=$_idProofImageBytes, _idProofImageName=$_idProofImageName',
      );
      _showErrorSnackbar('Please select an ID proof image.');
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

      // Upload images
      String? profileUrl;
      if (_profileImageBytes != null && _profileImageName != null) {
        profileUrl = await _uploadImageToCloudinary(
          _profileImageBytes!,
          _profileImageName!,
        );
        if (profileUrl == null) {
          _showErrorSnackbar('Failed to upload profile image.');
          setState(() => _isLoading = false);
          return;
        }
      } else {
        _showErrorSnackbar('Please select a profile image.');
        setState(() => _isLoading = false);
        return;
      }
      String? idProofUrl;
      if (_idProofImageBytes != null && _idProofImageName != null) {
        idProofUrl = await _uploadImageToCloudinary(
          _idProofImageBytes!,
          _idProofImageName!,
        );
        if (idProofUrl == null) {
          _showErrorSnackbar('Failed to upload ID proof image.');
          setState(() => _isLoading = false);
          return;
        }
      } else {
        _showErrorSnackbar('Please select an ID proof image.');
        setState(() => _isLoading = false);
        return;
      }

      // Create user
      print(
        'DEBUG: Registering with email=$email, pass=***, first=$first, last=$last, experience=$expStr, initialAmount=$initialAmount, location=$location, profileImageName=$_profileImageName, idProofImageName=$_idProofImageName, availableFrom=$availableFrom, availableTo=$availableTo',
      );
      await _auth.createUserWithEmailAndPassword(email: email, password: pass);
      await _auth.currentUser?.reload();
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        _showErrorSnackbar('User authentication failed. Please try again.');
        setState(() => _isLoading = false);
        return;
      }
      await currentUser.updateDisplayName('$first $last');

      // Save to Firestore
      final registrationRef = _firestore
          .collection('caretaker_registration')
          .doc(currentUser.uid);
      final registrationData = {
        'uid': currentUser.uid,
        'firstName': first,
        'lastName': last,
        'email': email,
        'experience': experienceInt,
        'profile_url': profileUrl,
        'id_proof_url': idProofUrl,
        'availability': {'from': availableFrom, 'to': availableTo},
        'initial_amount': initialAmount,
        'location': location,
        'userType': 'caretaker',
        'createdAt': FieldValue.serverTimestamp(),
        'profileCompleted': false,
        'verified': false,
        'password': pass, // Save password in a separate field
      };
      try {
        await registrationRef.set(registrationData, SetOptions(merge: true));
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          _showErrorSnackbar(
            'Permission denied: Please try again after a few seconds.',
          );
        } else {
          _showErrorSnackbar(
            'Database error: ${e.message ?? 'Please try again'}',
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Email verification
      try {
        await currentUser.sendEmailVerification();
      } catch (_) {}

      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CaretakerNavBar()),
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
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: PBMCTheme.buildBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // PBMC title like mother login
              Text(
                'PBMC',
                textAlign: TextAlign.center,
                style: GoogleFonts.greatVibes(
                  fontSize: 42,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Join as a Caretaker',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),

              // Card container for form
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: IndexedStack(
                    index: _currentStep,
                    children: [_buildStep1(), _buildStep2()],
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
                            color: Colors.white70,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Back',
                          style: GoogleFonts.poppins(color: Colors.white),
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
                        side: const BorderSide(color: Colors.white, width: 1.5),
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
                              _currentStep == 0 ? 'Next' : 'Register',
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
                    style: TextStyle(color: Colors.white),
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
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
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
          // Profile avatar picker
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile Image',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF0E0E0E),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFFF2F4F7),
                        child: _profileImageBytes != null
                            ? ClipOval(
                                child: Image.memory(
                                  _profileImageBytes!,
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.grey[600],
                              ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: _pickProfileImage,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: PBMCTheme.primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _profileImageName ?? 'No image selected',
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
                'ID Proof Image',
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
          _buildTextFormField(
            "Initial Amount",
            controller: _initialAmountController,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter initial amount';
              }
              if (double.tryParse(value) == null) {
                return 'Please enter a valid number';
              }
              return null;
            },
          ),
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
                  activeColor: const Color(0xFF51395E),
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
                            color: Color(0xFF51395E),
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
            color: const Color(0xFF0E0E0E),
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
            color: const Color(0xFF0E0E0E),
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
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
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
