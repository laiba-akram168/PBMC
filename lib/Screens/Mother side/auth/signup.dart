// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/gestures.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:pbmc/Screens/Mother%20side/Mother/profile_screen.dart';
// import '../../../constants/pbmc_theme.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// import 'login.dart';

// class SignUpScreen extends StatefulWidget {
//   const SignUpScreen({super.key});

//   @override
//   State<SignUpScreen> createState() => _SignUpScreenState();
// }

// class _SignUpScreenState extends State<SignUpScreen> {
//   final _formKey = GlobalKey<FormState>();
//   bool _hidePassword = true;
//   bool _hideConfirmPassword = true;
//   bool _isAgreed = false;
//   bool _isLoading = false;
//   String _selectedCountryCode = '+92'; // Default Pakistan

//   final TextEditingController _firstNameController = TextEditingController();
//   final TextEditingController _lastNameController = TextEditingController();
//   final TextEditingController _emailController = TextEditingController();
//   final FocusNode _emailFocusNode = FocusNode();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();
//   final TextEditingController _confirmPasswordController =
//       TextEditingController();

//   // Common country codes
//   final List<Map<String, String>> _countryCodes = [
//     {'code': '+92', 'name': 'Pakistan', 'flag': '🇵🇰'},
//     {'code': '+1', 'name': 'USA/Canada', 'flag': '🇺🇸'},
//     {'code': '+44', 'name': 'UK', 'flag': '🇬🇧'},
//     {'code': '+91', 'name': 'India', 'flag': '🇮🇳'},
//     {'code': '+86', 'name': 'China', 'flag': '🇨🇳'},
//     {'code': '+971', 'name': 'UAE', 'flag': '🇦🇪'},
//     {'code': '+966', 'name': 'Saudi Arabia', 'flag': '🇸🇦'},
//     {'code': '+61', 'name': 'Australia', 'flag': '🇦🇺'},
//     {'code': '+81', 'name': 'Japan', 'flag': '🇯🇵'},
//     {'code': '+82', 'name': 'South Korea', 'flag': '🇰🇷'},
//   ];

//   @override
//   void dispose() {
//     _firstNameController.dispose();
//     _lastNameController.dispose();
//     _emailController.dispose();
//     _emailFocusNode.dispose();
//     _phoneController.dispose();
//     _passwordController.dispose();
//     _confirmPasswordController.dispose();
//     super.dispose();
//   }

//   Future<void> _signUp() async {
//     if (!_formKey.currentState!.validate()) return;
//     if (!_isAgreed) {
//       _showSnackbar('Please agree to the privacy policy');
//       return;
//     }

//     // Save form to combine country code with phone
//     _formKey.currentState!.save();

//     setState(() => _isLoading = true);

//     try {
//       // Combine country code with phone number
//       final fullPhoneNumber =
//           _selectedCountryCode + _phoneController.text.trim();

//       final userCredential = await FirebaseAuth.instance
//           .createUserWithEmailAndPassword(
//             email: _emailController.text.trim(),
//             password: _passwordController.text,
//           );

//       final user = userCredential.user;
//       if (user == null) throw Exception("User creation failed");

//       // Send Firebase email verification
//       try {
//         await user.sendEmailVerification();
//         debugPrint("✅ Firebase verification email sent to ${user.email}");
//       } catch (emailError) {
//         debugPrint("❌ Failed to send verification email: $emailError");
//         // Continue with signup even if email fails
//       }

//       await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
//         'firstName': _firstNameController.text.trim(),
//         'lastName': _lastNameController.text.trim(),
//         'email': _emailController.text.trim(),
//         'phone': fullPhoneNumber,
//         'role': 'mother',
//         'uid': user.uid,
//         'emailVerified': false,
//         'createdAt': Timestamp.now(),
//       });

//       // Save login state for persistent login
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setString('userId', user.uid);
//       await prefs.setString('userEmail', user.email ?? '');
//       await prefs.setString('role', 'mother');

//       // ✅ Send custom EmailJS welcome email
//       try {
//         await sendEmailViaEmailJS(
//           firstName: _firstNameController.text.trim(),
//           lastName: _lastNameController.text.trim(),
//           email: _emailController.text.trim(),
//         );
//       } catch (emailJsError) {
//         debugPrint("❌ EmailJS failed: $emailJsError");
//         // Continue with signup even if welcome email fails
//       }

//       _showSnackbar(
//         "Signup successful! Please check your email (${user.email}) to verify your account.",
//       );

//       // Sign out user until they verify email
//       await FirebaseAuth.instance.signOut();

//       // Navigate to login screen
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const LoginScreen()),
//       );
//     } on FirebaseAuthException catch (e) {
//       String error = 'Signup failed';
//       if (e.code == 'email-already-in-use') {
//         error = 'Email is already in use';
//       } else if (e.code == 'invalid-email') {
//         error = 'Invalid email address';
//       } else if (e.code == 'weak-password') {
//         error = 'Password should be at least 6 characters';
//       }
//       _showSnackbar(error);
//     } catch (e) {
//       _showSnackbar('Unexpected error: ${e.toString()}');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   Future<void> sendEmailViaEmailJS({
//     required String firstName,
//     required String lastName,
//     required String email,
//   }) async {
//     try {
//       const serviceId = 'service_dzwa39t';
//       const templateId = 'template_a58c5sb';
//       const userId = "POXlKVTTICiHchmzz";

//       final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

//       debugPrint("📧 Sending welcome email to $email via EmailJS...");

//       final response = await http.post(
//         url,
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'service_id': serviceId,
//           'template_id': templateId,
//           'user_id': userId,
//           'template_params': {
//             'firstName': firstName,
//             'lastName': lastName,
//             'email': email,
//             'to_email': email,
//           },
//         }),
//       );

//       if (response.statusCode == 200) {
//         debugPrint("✅ Welcome email sent successfully via EmailJS to $email");
//       } else {
//         debugPrint(
//           "❌ EmailJS failed with status ${response.statusCode}: ${response.body}",
//         );
//         throw Exception("EmailJS failed: ${response.body}");
//       }
//     } catch (e) {
//       debugPrint("❌ EmailJS error: $e");
//       rethrow;
//     }
//   }

//   // Create or update Firestore user record after social login
//   Future<void> _createOrUpdateUserFromAuth(User user) async {
//     final parts = (user.displayName ?? '').split(' ');
//     final first = parts.isNotEmpty
//         ? parts.first
//         : _firstNameController.text.trim();
//     final last = parts.length > 1
//         ? parts.sublist(1).join(' ')
//         : _lastNameController.text.trim();

//     await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
//       'firstName': first,
//       'lastName': last,
//       'email': user.email ?? '',
//       'phone': user.phoneNumber ?? _phoneController.text.trim(),
//       'role': 'mother',
//       'uid': user.uid,
//       'createdAt': Timestamp.now(),
//     }, SetOptions(merge: true));
//   }

//   Future<void> _signInWithGoogle() async {
//     setState(() => _isLoading = true);
//     try {
//       final userCred = await FirebaseAuth.instance.signInWithProvider(
//         GoogleAuthProvider(),
//       );
//       final user = userCred.user;
//       if (user != null) {
//         await _createOrUpdateUserFromAuth(user);

//         // Save login state for persistent login
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setString('userId', user.uid);
//         await prefs.setString('userEmail', user.email ?? '');
//         await prefs.setString('role', 'mother');

//         if (!mounted) return;
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(
//             builder: (_) =>
//                 MotherProfileScreen(userId: user.uid, email: user.email ?? ''),
//           ),
//         );
//       }
//     } catch (e) {
//       _showSnackbar('Google sign-in failed: $e');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _signInWithFacebook() async {
//     setState(() => _isLoading = true);
//     try {
//       final userCred = await FirebaseAuth.instance.signInWithProvider(
//         FacebookAuthProvider(),
//       );
//       final user = userCred.user;
//       if (user != null) {
//         await _createOrUpdateUserFromAuth(user);

//         // Save login state for persistent login
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setString('userId', user.uid);
//         await prefs.setString('userEmail', user.email ?? '');
//         await prefs.setString('role', 'mother');

//         if (!mounted) return;
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(
//             builder: (_) =>
//                 MotherProfileScreen(userId: user.uid, email: user.email ?? ''),
//           ),
//         );
//       }
//     } catch (e) {
//       _showSnackbar('Facebook sign-in failed: $e');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _signInWithPhone() async {
//     final phone = _phoneController.text.trim();
//     if (phone.isEmpty) {
//       _showSnackbar('Please enter a phone number first');
//       return;
//     }

//     setState(() => _isLoading = true);
//     try {
//       await FirebaseAuth.instance.verifyPhoneNumber(
//         phoneNumber: phone,
//         verificationCompleted: (PhoneAuthCredential credential) async {
//           // Auto-retrieval or instant validation
//           final userCredential = await FirebaseAuth.instance
//               .signInWithCredential(credential);
//           final user = userCredential.user;
//           if (user != null) {
//             await _createOrUpdateUserFromAuth(user);

//             // Save login state for persistent login
//             final prefs = await SharedPreferences.getInstance();
//             await prefs.setString('userId', user.uid);
//             await prefs.setString('userEmail', user.email ?? '');
//             await prefs.setString('role', 'mother');

//             Navigator.pushReplacement(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => MotherProfileScreen(
//                   userId: user.uid,
//                   email: user.email ?? '',
//                 ),
//               ),
//             );
//           }
//         },
//         verificationFailed: (FirebaseAuthException e) {
//           _showSnackbar('Phone verification failed: ${e.message}');
//         },
//         codeSent: (String verificationId, int? resendToken) async {
//           // Ask user for the SMS code
//           final smsController = TextEditingController();
//           final submitted = await showDialog<bool>(
//             context: context,
//             barrierDismissible: false,
//             builder: (context) => AlertDialog(
//               title: const Text('Enter SMS code'),
//               content: TextField(
//                 controller: smsController,
//                 keyboardType: TextInputType.number,
//                 decoration: const InputDecoration(hintText: 'SMS code'),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.of(context).pop(false),
//                   child: const Text('Cancel'),
//                 ),
//                 ElevatedButton(
//                   onPressed: () => Navigator.of(context).pop(true),
//                   child: const Text('Verify'),
//                 ),
//               ],
//             ),
//           );

//           if (submitted == true) {
//             final smsCode = smsController.text.trim();
//             final credential = PhoneAuthProvider.credential(
//               verificationId: verificationId,
//               smsCode: smsCode,
//             );

//             final userCredential = await FirebaseAuth.instance
//                 .signInWithCredential(credential);
//             final user = userCredential.user;
//             if (user != null) {
//               await _createOrUpdateUserFromAuth(user);

//               // Save login state for persistent login
//               final prefs = await SharedPreferences.getInstance();
//               await prefs.setString('userId', user.uid);
//               await prefs.setString('userEmail', user.email ?? '');
//               await prefs.setString('role', 'mother');

//               Navigator.pushReplacement(
//                 context,
//                 MaterialPageRoute(
//                   builder: (_) => MotherProfileScreen(
//                     userId: user.uid,
//                     email: user.email ?? '',
//                   ),
//                 ),
//               );
//             }
//           }
//         },
//         codeAutoRetrievalTimeout: (String verificationId) {},
//       );
//     } catch (e) {
//       _showSnackbar('Phone sign-in failed: ${e.toString()}');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   void _showSnackbar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.deepPurple,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: PBMCTheme.buildBackground(
//         child: Form(
//           key: _formKey,
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
//             physics: const BouncingScrollPhysics(),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 // Logo/Title - Cleaner design
//                 const SizedBox(height: 40),
//                 Text(
//                   "Create Account",
//                   style: GoogleFonts.poppins(
//                     color: Colors.white,
//                     fontSize: 28,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   "Join our community today",
//                   style: GoogleFonts.poppins(
//                     color: Colors.white70,
//                     fontSize: 14,
//                   ),
//                 ),
//                 const SizedBox(height: 32),

//                 // Name Fields - Cleaner layout
//                 Row(
//                   children: [
//                     Expanded(
//                       child: _buildCleanTextFormField(
//                         "First Name",
//                         controller: _firstNameController,
//                         validator: (value) {
//                           if (value == null || value.isEmpty) {
//                             return 'Please enter your first name';
//                           }
//                           return null;
//                         },
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: _buildCleanTextFormField(
//                         "Last Name",
//                         controller: _lastNameController,
//                         validator: (value) {
//                           if (value == null || value.isEmpty) {
//                             return 'Please enter your last name';
//                           }
//                           return null;
//                         },
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),

//                 // Email Field
//                 _buildCleanTextFormField(
//                   "Email",
//                   controller: _emailController,
//                   focusNode: _emailFocusNode,
//                   keyboardType: TextInputType.emailAddress,
//                   validator: (value) {
//                     if (value == null || value.isEmpty) {
//                       return 'Please enter your email';
//                     }
//                     if (!RegExp(
//                       r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
//                     ).hasMatch(value)) {
//                       return 'Please enter a valid email';
//                     }
//                     return null;
//                   },
//                 ),
//                 const SizedBox(height: 16),

//                 // Phone Field with Country Code
//                 _buildPhoneFieldWithCountryCode(),
//                 const SizedBox(height: 16),

//                 // Password Fields
//                 _buildCleanPasswordFormField(
//                   "Password",
//                   _hidePassword,
//                   _passwordController,
//                   () => setState(() => _hidePassword = !_hidePassword),
//                   validator: (value) {
//                     if (value == null || value.isEmpty) {
//                       return 'Please enter a password';
//                     }
//                     if (value.length < 6) {
//                       return 'Password must be at least 6 characters';
//                     }
//                     return null;
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 _buildCleanPasswordFormField(
//                   "Confirm Password",
//                   _hideConfirmPassword,
//                   _confirmPasswordController,
//                   () => setState(
//                     () => _hideConfirmPassword = !_hideConfirmPassword,
//                   ),
//                   validator: (value) {
//                     if (value != _passwordController.text) {
//                       return 'Passwords do not match';
//                     }
//                     return null;
//                   },
//                 ),
//                 const SizedBox(height: 16),

//                 Row(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Container(
//                       width: 20,
//                       height: 20,
//                       margin: const EdgeInsets.only(top: 2, right: 12),
//                       child: Checkbox(
//                         value: _isAgreed,
//                         onChanged: (value) =>
//                             setState(() => _isAgreed = value ?? false),
//                         activeColor: const Color(0xFF9E85C4),
//                         checkColor: Colors.white,
//                         side: const BorderSide(color: Colors.white70),
//                         materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(4),
//                         ),
//                       ),
//                     ),
//                     Expanded(
//                       child: Padding(
//                         padding: const EdgeInsets.only(top: 2),
//                         child: RichText(
//                           text: TextSpan(
//                             style: GoogleFonts.poppins(
//                               color: Colors.white70,
//                               fontSize: 13,
//                             ),
//                             children: [
//                               const TextSpan(text: 'I agree to the '),
//                               TextSpan(
//                                 text: 'Terms & Conditions',
//                                 style: const TextStyle(
//                                   color: Colors.white,
//                                   fontWeight: FontWeight.w500,
//                                   decoration: TextDecoration.underline,
//                                 ),
//                                 recognizer: TapGestureRecognizer()
//                                   ..onTap = () {
//                                     // Navigate to terms screen
//                                   },
//                               ),
//                               const TextSpan(text: ' and '),
//                               TextSpan(
//                                 text: 'Privacy Policy',
//                                 style: const TextStyle(
//                                   color: Colors.white,
//                                   fontWeight: FontWeight.w500,
//                                   decoration: TextDecoration.underline,
//                                 ),
//                                 recognizer: TapGestureRecognizer()
//                                   ..onTap = () {
//                                     // Navigate to privacy policy screen
//                                   },
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 24),

//                 // Sign Up Button - Clean modern design
//                 SizedBox(
//                   width: double.infinity,
//                   height: 48,
//                   child: ElevatedButton(
//                     onPressed: _isLoading ? null : _signUp,
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF9E85C4),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       elevation: 0,
//                       shadowColor: Colors.transparent,
//                     ),
//                     child: _isLoading
//                         ? const SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 2,
//                               color: Colors.white,
//                             ),
//                           )
//                         : Text(
//                             "Sign Up",
//                             style: GoogleFonts.poppins(
//                               color: Colors.white,
//                               fontSize: 16,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                   ),
//                 ),
//                 const SizedBox(height: 24),

//                 // Divider with "or" text
//                 Row(
//                   children: [
//                     Expanded(
//                       child: Divider(
//                         color: Colors.white.withOpacity(0.3),
//                         thickness: 1,
//                       ),
//                     ),
//                     Padding(
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       child: Text(
//                         "or continue with",
//                         style: GoogleFonts.poppins(
//                           color: Colors.white70,
//                           fontSize: 13,
//                         ),
//                       ),
//                     ),
//                     Expanded(
//                       child: Divider(
//                         color: Colors.white.withOpacity(0.3),
//                         thickness: 1,
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 24),

//                 // Social sign-in buttons - stacked vertically
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     _buildSocialButton(
//                       icon: FontAwesomeIcons.google,
//                       label: 'Continue with Google',
//                       onPressed: _isLoading ? null : _signInWithGoogle,
//                       color: Colors.white,
//                     ),
//                     const SizedBox(height: 12),
//                     _buildSocialButton(
//                       icon: FontAwesomeIcons.facebook,
//                       label: 'Continue with Facebook',
//                       onPressed: _isLoading ? null : _signInWithFacebook,
//                       color: Colors.white,
//                     ),
//                     const SizedBox(height: 12),
//                     // _buildSocialButton(
//                     //   icon: FontAwesomeIcons.envelope,
//                     //   label: 'Use Email',
//                     //   onPressed: _isLoading
//                     //       ? null
//                     //       : () {
//                     //           // focus email field to let user quickly sign up with form
//                     //           FocusScope.of(
//                     //             context,
//                     //           ).requestFocus(_emailFocusNode);
//                     //         },
//                     //   color: Colors.white,
//                     // ),
//                     // const SizedBox(height: 12),
//                     _buildSocialButton(
//                       icon: FontAwesomeIcons.phone,
//                       label: 'Continue with Phone',
//                       onPressed: _isLoading ? null : _signInWithPhone,
//                       color: Colors.white,
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 32),

//                 // Already have an account - Cleaner design
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text(
//                       "Already have an account? ",
//                       style: GoogleFonts.poppins(
//                         color: Colors.white70,
//                         fontSize: 14,
//                       ),
//                     ),
//                     GestureDetector(
//                       onTap: () {
//                         Navigator.push(
//                           context,
//                           MaterialPageRoute(
//                             builder: (context) => const LoginScreen(),
//                           ),
//                         );
//                       },
//                       child: Text(
//                         "Sign In",
//                         style: GoogleFonts.poppins(
//                           color: const Color(0xFF9E85C4),
//                           fontSize: 14,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 20),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildPhoneFieldWithCountryCode() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           "Phone Number",
//           style: GoogleFonts.poppins(
//             color: Colors.white,
//             fontSize: 14,
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         const SizedBox(height: 8),
//         Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(8),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.05),
//                 blurRadius: 4,
//                 offset: const Offset(0, 2),
//               ),
//             ],
//           ),
//           child: Row(
//             children: [
//               // Country Code Dropdown
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8),
//                 decoration: BoxDecoration(
//                   border: Border(
//                     right: BorderSide(color: Colors.grey.shade300, width: 1),
//                   ),
//                 ),
//                 child: DropdownButtonHideUnderline(
//                   child: DropdownButton<String>(
//                     value: _selectedCountryCode,
//                     icon: Icon(Icons.arrow_drop_down, color: Colors.grey[700]),
//                     style: GoogleFonts.poppins(
//                       color: Colors.black87,
//                       fontSize: 15,
//                     ),
//                     onChanged: (String? newValue) {
//                       setState(() {
//                         _selectedCountryCode = newValue!;
//                       });
//                     },
//                     items: _countryCodes.map((country) {
//                       return DropdownMenuItem<String>(
//                         value: country['code'],
//                         child: Row(
//                           children: [
//                             Text(
//                               country['flag']!,
//                               style: const TextStyle(fontSize: 20),
//                             ),
//                             const SizedBox(width: 8),
//                             Text(country['code']!),
//                           ],
//                         ),
//                       );
//                     }).toList(),
//                   ),
//                 ),
//               ),
//               // Phone Number Input
//               Expanded(
//                 child: TextFormField(
//                   controller: _phoneController,
//                   keyboardType: TextInputType.phone,
//                   maxLength: 12,
//                   style: GoogleFonts.poppins(
//                     color: Colors.black87,
//                     fontSize: 15,
//                   ),
//                   decoration: InputDecoration(
//                     filled: true,
//                     fillColor: Colors.white,
//                     hintText: _selectedCountryCode == '+92'
//                         ? '3001234567'
//                         : 'Phone number',
//                     hintStyle: GoogleFonts.poppins(
//                       color: Colors.grey[600],
//                       fontSize: 15,
//                     ),
//                     counterText: "",
//                     contentPadding: const EdgeInsets.symmetric(
//                       horizontal: 16,
//                       vertical: 14,
//                     ),
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: BorderSide.none,
//                     ),
//                     enabledBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: BorderSide.none,
//                     ),
//                     focusedBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: const BorderSide(
//                         color: Color(0xFF9E85C4),
//                         width: 2,
//                       ),
//                     ),
//                     errorBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: const BorderSide(color: Colors.redAccent),
//                     ),
//                     focusedErrorBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: const BorderSide(
//                         color: Colors.redAccent,
//                         width: 2,
//                       ),
//                     ),
//                   ),
//                   validator: (value) {
//                     if (value == null || value.isEmpty) {
//                       return 'Enter phone number';
//                     }
//                     if (!RegExp(r'^\d+$').hasMatch(value)) {
//                       return 'Only digits allowed';
//                     }
//                     if (value.length < 10) {
//                       return 'Must be at least 10 digits';
//                     }
//                     return null;
//                   },
//                   onSaved: (value) {
//                     // Combine country code with phone number
//                     if (value != null && value.isNotEmpty) {
//                       _phoneController.text = _selectedCountryCode + value;
//                     }
//                   },
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildCleanTextFormField(
//     String label, {
//     required TextEditingController controller,
//     TextInputType? keyboardType,
//     String? Function(String?)? validator,
//     FocusNode? focusNode,
//     Widget? suffixIcon,
//     int? maxLength,
//     String? hintText,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: GoogleFonts.poppins(
//             color: Colors.white,
//             fontSize: 14,
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         const SizedBox(height: 8),
//         Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(8),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.05),
//                 blurRadius: 4,
//                 offset: const Offset(0, 2),
//               ),
//             ],
//           ),
//           child: TextFormField(
//             controller: controller,
//             focusNode: focusNode,
//             keyboardType: keyboardType,
//             maxLength: maxLength,
//             style: GoogleFonts.poppins(color: Colors.black87, fontSize: 15),
//             decoration: InputDecoration(
//               filled: true,
//               fillColor: Colors.white,
//               hintText: hintText,
//               hintStyle: GoogleFonts.poppins(
//                 color: Colors.grey[600],
//                 fontSize: 15,
//               ),
//               counterText: maxLength != null ? "" : null,
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//                 vertical: 14,
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide.none,
//               ),
//               enabledBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide.none,
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(
//                   color: Color(0xFF9E85C4),
//                   width: 2,
//                 ),
//               ),
//               errorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: Colors.redAccent),
//               ),
//               focusedErrorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: Colors.redAccent, width: 2),
//               ),
//               suffixIcon: suffixIcon,
//             ),
//             validator: validator,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildCleanPasswordFormField(
//     String label,
//     bool obscureText,
//     TextEditingController controller,
//     VoidCallback onToggleVisibility, {
//     String? Function(String?)? validator,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: GoogleFonts.poppins(
//             color: Colors.white,
//             fontSize: 14,
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         const SizedBox(height: 8),
//         Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(8),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.05),
//                 blurRadius: 4,
//                 offset: const Offset(0, 2),
//               ),
//             ],
//           ),
//           child: TextFormField(
//             controller: controller,
//             obscureText: obscureText,
//             style: GoogleFonts.poppins(color: Colors.black87, fontSize: 15),
//             decoration: InputDecoration(
//               filled: true,
//               fillColor: Colors.white,
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//                 vertical: 14,
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide.none,
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(
//                   color: Color(0xFF9E85C4),
//                   width: 2,
//                 ),
//               ),
//               errorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: Colors.redAccent),
//               ),
//               focusedErrorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: Colors.redAccent, width: 2),
//               ),
//               suffixIcon: IconButton(
//                 icon: Icon(
//                   obscureText ? Icons.visibility_off : Icons.visibility,
//                   color: Colors.grey[600],
//                   size: 20,
//                 ),
//                 onPressed: onToggleVisibility,
//                 padding: const EdgeInsets.only(right: 8),
//               ),
//             ),
//             validator: validator,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildSocialButton({
//     required IconData icon,
//     required String label,
//     required VoidCallback? onPressed,
//     required Color color,
//   }) {
//     return SizedBox(
//       height: 44,
//       child: OutlinedButton(
//         onPressed: onPressed,
//         style: OutlinedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           foregroundColor: color,
//           side: BorderSide(color: Colors.white.withOpacity(0.3), width: 1),
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           padding: const EdgeInsets.symmetric(horizontal: 12),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             FaIcon(icon, size: 16, color: color),
//             const SizedBox(width: 8),
//             Text(
//               label,
//               style: GoogleFonts.poppins(
//                 color: color,
//                 fontSize: 13,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbmc/Screens/Mother%20side/Mother/profile_screen.dart';
import '../../../constants/pbmc_theme.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'login.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isAgreed = false;
  bool _isLoading = false;
  String _selectedCountryCode = '+92'; // Default Pakistan

  // Theme Colors
  final Color primaryColor = PBMCTheme.motherPrimary;
  final Color secondaryColor = PBMCTheme.motherSecondary;
  final Color accentColor = PBMCTheme.motherAccent;
  final Color pinkAccent = PBMCTheme.motherAccent;
  final Color darkPrimary = PBMCTheme.motherDark;
  final Color darkSecondary = PBMCTheme.motherSecondary;
  final Color darkAccent = PBMCTheme.motherSecondary;

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Common country codes
  final List<Map<String, String>> _countryCodes = [
    {'code': '+92', 'name': 'Pakistan', 'flag': '🇵🇰'},
    {'code': '+1', 'name': 'USA/Canada', 'flag': '🇺🇸'},
    {'code': '+44', 'name': 'UK', 'flag': '🇬🇧'},
    {'code': '+91', 'name': 'India', 'flag': '🇮🇳'},
    {'code': '+86', 'name': 'China', 'flag': '🇨🇳'},
    {'code': '+971', 'name': 'UAE', 'flag': '🇦🇪'},
    {'code': '+966', 'name': 'Saudi Arabia', 'flag': '🇸🇦'},
    {'code': '+61', 'name': 'Australia', 'flag': '🇦🇺'},
    {'code': '+81', 'name': 'Japan', 'flag': '🇯🇵'},
    {'code': '+82', 'name': 'South Korea', 'flag': '🇰🇷'},
  ];

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _emailFocusNode.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String normalizePhoneNumber(String phoneNumber, String countryCode) {
    // Remove all non-digit characters
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

    // Remove leading zeros
    cleaned = cleaned.replaceFirst(RegExp(r'^0+'), '');

    // If already starts with country code digits, don't add again
    final countryCodeDigits = countryCode.replaceAll('+', '');

    if (cleaned.startsWith(countryCodeDigits)) {
      return '+$cleaned';
    } else {
      return '$countryCode$cleaned';
    }
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isAgreed) {
      _showSnackbar('Please agree to the privacy policy');
      return;
    }

    // Save form to combine country code with phone
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      // Normalize and combine country code with phone number
      final fullPhoneNumber = normalizePhoneNumber(
        _phoneController.text.trim(),
        _selectedCountryCode,
      );

      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      final user = userCredential.user;
      if (user == null) throw Exception("User creation failed");

      // Send Firebase email verification
      try {
        await user.sendEmailVerification();
        debugPrint("✅ Firebase verification email sent to ${user.email}");
      } catch (emailError) {
        debugPrint("❌ Failed to send verification email: $emailError");
        // Continue with signup even if email fails
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': fullPhoneNumber,
        'role': 'mother',
        'uid': user.uid,
        'emailVerified': false,
        'createdAt': Timestamp.now(),
      });

      // Save login state for persistent login
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', user.uid);
      await prefs.setString('userEmail', user.email ?? '');
      await prefs.setString('role', 'mother');

      // ✅ Send custom EmailJS welcome email
      try {
        await sendEmailViaEmailJS(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
        );
      } catch (emailJsError) {
        debugPrint("❌ EmailJS failed: $emailJsError");
        // Continue with signup even if welcome email fails
      }

      _showSnackbar(
        "Signup successful! Please check your email (${user.email}) to verify your account.",
      );

      // Sign out user until they verify email
      await FirebaseAuth.instance.signOut();

      // Navigate to login screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String error = 'Signup failed';
      if (e.code == 'email-already-in-use') {
        error = 'Email is already in use';
      } else if (e.code == 'invalid-email') {
        error = 'Invalid email address';
      } else if (e.code == 'weak-password') {
        error = 'Password should be at least 6 characters';
      }
      _showSnackbar(error);
    } catch (e) {
      _showSnackbar('Unexpected error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> sendEmailViaEmailJS({
    required String firstName,
    required String lastName,
    required String email,
  }) async {
    try {
      const serviceId = 'service_dzwa39t';
      const templateId = 'template_a58c5sb';
      const userId = "POXlKVTTICiHchmzz";

      final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

      debugPrint("📧 Sending welcome email to $email via EmailJS...");

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': serviceId,
          'template_id': templateId,
          'user_id': userId,
          'template_params': {
            'firstName': firstName,
            'lastName': lastName,
            'email': email,
            'to_email': email,
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ Welcome email sent successfully via EmailJS to $email");
      } else {
        debugPrint(
          "❌ EmailJS failed with status ${response.statusCode}: ${response.body}",
        );
        throw Exception("EmailJS failed: ${response.body}");
      }
    } catch (e) {
      debugPrint("❌ EmailJS error: $e");
      rethrow;
    }
  }

  // Create or update Firestore user record after social login
  Future<void> _createOrUpdateUserFromAuth(User user) async {
    final parts = (user.displayName ?? '').split(' ');
    final first = parts.isNotEmpty
        ? parts.first
        : _firstNameController.text.trim();
    final last = parts.length > 1
        ? parts.sublist(1).join(' ')
        : _lastNameController.text.trim();

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'firstName': first,
      'lastName': last,
      'email': user.email ?? '',
      'phone': user.phoneNumber ?? _phoneController.text.trim(),
      'role': 'mother',
      'uid': user.uid,
      'createdAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final userCred = await FirebaseAuth.instance.signInWithProvider(
        GoogleAuthProvider(),
      );
      final user = userCred.user;
      if (user != null) {
        await _createOrUpdateUserFromAuth(user);

        // Save login state for persistent login
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userId', user.uid);
        await prefs.setString('userEmail', user.email ?? '');
        await prefs.setString('role', 'mother');

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MotherProfileScreen(userId: user.uid, email: user.email ?? ''),
          ),
        );
      }
    } catch (e) {
      _showSnackbar('Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithFacebook() async {
    setState(() => _isLoading = true);
    try {
      final userCred = await FirebaseAuth.instance.signInWithProvider(
        FacebookAuthProvider(),
      );
      final user = userCred.user;
      if (user != null) {
        await _createOrUpdateUserFromAuth(user);

        // Save login state for persistent login
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userId', user.uid);
        await prefs.setString('userEmail', user.email ?? '');
        await prefs.setString('role', 'mother');

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MotherProfileScreen(userId: user.uid, email: user.email ?? ''),
          ),
        );
      }
    } catch (e) {
      _showSnackbar('Facebook sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithPhone() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      _showSnackbar('Please enter a phone number first');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-retrieval or instant validation
          final userCredential = await FirebaseAuth.instance
              .signInWithCredential(credential);
          final user = userCredential.user;
          if (user != null) {
            await _createOrUpdateUserFromAuth(user);

            // Save login state for persistent login
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('userId', user.uid);
            await prefs.setString('userEmail', user.email ?? '');
            await prefs.setString('role', 'mother');

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MotherProfileScreen(
                  userId: user.uid,
                  email: user.email ?? '',
                ),
              ),
            );
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _showSnackbar('Phone verification failed: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) async {
          // Ask user for the SMS code
          final smsController = TextEditingController();
          final submitted = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('Enter SMS code'),
              content: TextField(
                controller: smsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'SMS code'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Verify'),
                ),
              ],
            ),
          );

          if (submitted == true) {
            final smsCode = smsController.text.trim();
            final credential = PhoneAuthProvider.credential(
              verificationId: verificationId,
              smsCode: smsCode,
            );

            final userCredential = await FirebaseAuth.instance
                .signInWithCredential(credential);
            final user = userCredential.user;
            if (user != null) {
              await _createOrUpdateUserFromAuth(user);

              // Save login state for persistent login
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('userId', user.uid);
              await prefs.setString('userEmail', user.email ?? '');
              await prefs.setString('role', 'mother');

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => MotherProfileScreen(
                    userId: user.uid,
                    email: user.email ?? '',
                  ),
                ),
              );
            }
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      _showSnackbar('Phone sign-in failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: PBMCTheme.motherPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo/Title - Cleaner design
                const SizedBox(height: 40),
                Text(
                  "Create Account",
                  style: GoogleFonts.poppins(
                    color: PBMCTheme.motherTextPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Join our community today",
                  style: GoogleFonts.poppins(
                    color: PBMCTheme.motherTextSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 32),

                // Name Fields - Cleaner layout
                Row(
                  children: [
                    Expanded(
                      child: _buildCleanTextFormField(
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
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCleanTextFormField(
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
                const SizedBox(height: 16),

                // Email Field
                _buildCleanTextFormField(
                  "Email",
                  controller: _emailController,
                  focusNode: _emailFocusNode,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!RegExp(
                      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                    ).hasMatch(value)) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Phone Field with Country Code
                _buildPhoneFieldWithCountryCode(),
                const SizedBox(height: 16),

                // Password Fields
                _buildCleanPasswordFormField(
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
                const SizedBox(height: 16),
                _buildCleanPasswordFormField(
                  "Confirm Password",
                  _hideConfirmPassword,
                  _confirmPasswordController,
                  () => setState(
                    () => _hideConfirmPassword = !_hideConfirmPassword,
                  ),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(top: 2, right: 12),
                      child: Checkbox(
                        value: _isAgreed,
                        onChanged: (value) =>
                            setState(() => _isAgreed = value ?? false),
                        activeColor: PBMCTheme.motherPrimary,
                        checkColor: Colors.white,
                        side: BorderSide(
                          color: PBMCTheme.motherTextSecondary.withOpacity(0.6),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: RichText(
                          text: TextSpan(
                            style: GoogleFonts.poppins(
                              color: PBMCTheme.motherTextSecondary,
                              fontSize: 13,
                            ),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms & Conditions',
                                style: TextStyle(
                                  color: PBMCTheme.motherTextPrimary,
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.underline,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    // Navigate to terms screen
                                  },
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: TextStyle(
                                  color: PBMCTheme.motherTextPrimary,
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.underline,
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
                const SizedBox(height: 24),

                // Sign Up Button - Clean modern design
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.motherPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: PBMCTheme.motherTextPrimary,
                            ),
                          )
                        : Text(
                            "Sign Up",
                            style: GoogleFonts.poppins(
                              color: PBMCTheme.motherTextPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Divider with "or" text
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: PBMCTheme.motherSecondary.withOpacity(0.3),
                        thickness: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "or continue with",
                        style: GoogleFonts.poppins(
                          color: PBMCTheme.motherTextSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: PBMCTheme.motherSecondary.withOpacity(0.3),
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Social sign-in buttons - stacked vertically
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSocialButton(
                      icon: FontAwesomeIcons.google,
                      label: 'Continue with Google',
                      onPressed: _isLoading ? null : _signInWithGoogle,
                      color: PBMCTheme.motherTextPrimary,
                    ),
                    const SizedBox(height: 12),
                    _buildSocialButton(
                      icon: FontAwesomeIcons.facebook,
                      label: 'Continue with Facebook',
                      onPressed: _isLoading ? null : _signInWithFacebook,
                      color: PBMCTheme.motherTextPrimary,
                    ),
                    const SizedBox(height: 12),
                    // _buildSocialButton(
                    //   icon: FontAwesomeIcons.envelope,
                    //   label: 'Use Email',
                    //   onPressed: _isLoading
                    //       ? null
                    //       : () {
                    //           // focus email field to let user quickly sign up with form
                    //           FocusScope.of(
                    //             context,
                    //           ).requestFocus(_emailFocusNode);
                    //         },
                    //   color: Colors.white,
                    // ),
                    // const SizedBox(height: 12),
                    _buildSocialButton(
                      icon: FontAwesomeIcons.phone,
                      label: 'Continue with Phone',
                      onPressed: _isLoading ? null : _signInWithPhone,
                      color: PBMCTheme.motherTextPrimary,
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Already have an account - Cleaner design
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Already have an account? ",
                      style: GoogleFonts.poppins(
                        color: PBMCTheme.motherTextSecondary,
                        fontSize: 14,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                      child: Text(
                        "Sign In",
                        style: GoogleFonts.poppins(
                          color: PBMCTheme.motherPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneFieldWithCountryCode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Phone Number",
          style: GoogleFonts.poppins(
            color: PBMCTheme.motherTextPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Country Code Dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCountryCode,
                    icon: Icon(Icons.arrow_drop_down, color: Colors.grey[700]),
                    style: GoogleFonts.poppins(
                      color: Colors.black87,
                      fontSize: 15,
                    ),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedCountryCode = newValue!;
                      });
                    },
                    items: _countryCodes.map((country) {
                      return DropdownMenuItem<String>(
                        value: country['code'],
                        child: Row(
                          children: [
                            Text(
                              country['flag']!,
                              style: const TextStyle(fontSize: 20),
                            ),
                            const SizedBox(width: 8),
                            Text(country['code']!),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              // Phone Number Input
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 12,
                  style: GoogleFonts.poppins(
                    color: Colors.black87,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: _selectedCountryCode == '+92'
                        ? '3001234567'
                        : 'Phone number',
                    hintStyle: GoogleFonts.poppins(
                      color: Colors.grey[600],
                      fontSize: 15,
                    ),
                    counterText: "",
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: PBMCTheme.motherPrimary,
                        width: 2,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.redAccent),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter phone number';
                    }
                    if (!RegExp(r'^\d+$').hasMatch(value)) {
                      return 'Only digits allowed';
                    }
                    if (value.length < 10) {
                      return 'Must be at least 10 digits';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    if (value != null && value.isNotEmpty) {
                      _phoneController.text = _selectedCountryCode + value;
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCleanTextFormField(
    String label, {
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    FocusNode? focusNode,
    Widget? suffixIcon,
    int? maxLength,
    String? hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: PBMCTheme.motherTextPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 255, 255, 255),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            maxLength: maxLength,
            style: GoogleFonts.poppins(
              color: PBMCTheme.motherTextPrimary,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.motherCardLight,
              hintText: hintText,
              hintStyle: GoogleFonts.poppins(
                color: PBMCTheme.motherTextSecondary,
                fontSize: 15,
              ),
              counterText: maxLength != null ? "" : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: PBMCTheme.motherPrimary,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.redAccent, width: 2),
              ),
              suffixIcon: suffixIcon,
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }

  Widget _buildCleanPasswordFormField(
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
            color: PBMCTheme.motherTextPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            style: GoogleFonts.poppins(
              color: PBMCTheme.motherTextPrimary,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.motherCardLight,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: PBMCTheme.motherPrimary,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.redAccent, width: 2),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey[600],
                  size: 20,
                ),
                onPressed: onToggleVisibility,
                padding: const EdgeInsets.only(right: 8),
              ),
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required Color color,
  }) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: color,
          side: BorderSide(
            color: PBMCTheme.motherTextSecondary.withOpacity(0.4),
            width: 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
