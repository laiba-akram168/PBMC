// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:pbmc/constants/pbmc_theme.dart';
// import 'package:pbmc/utils/fcm_utils.dart';
// import 'package:shared_preferences/shared_preferences.dart';

// import '../../Navigation/Mothernavbar.dart';
// import 'doctorForgetPass.dart';
// import 'signup.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({Key? key}) : super(key: key);

//   @override
//   _LoginScreenState createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final _formKey = GlobalKey<FormState>();
//   bool _obscureText = true;
//   bool _isLoading = false;
//   bool _rememberMe = false;

//   final TextEditingController _emailController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();

//   @override
//   void dispose() {
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   Future<void> _login() async {
//     if (!_formKey.currentState!.validate()) return;
//     setState(() => _isLoading = true);

//     try {
//       final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
//         email: _emailController.text.trim(),
//         password: _passwordController.text,
//       );

//       final user = credential.user;
//       if (user == null) {
//         _showErrorSnackbar("Login failed. Try again.");
//         return;
//       }

//       // 🔴 Removed email verification check
//       // if (!user.emailVerified) {
//       //   _showErrorSnackbar("Email not verified. Please verify your email.");
//       //   return;
//       // }

//       // Save FCM token for mother after login
//       await FcmUtils.saveToken(roleCollection: 'users');

//       final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
//       final userData = doc.data();

//       if (userData == null) {
//         _showErrorSnackbar("User data not found.");
//         return;
//       }

//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setString('userId', user.uid);
//       await prefs.setString('userEmail', user.email ?? '');
//       await prefs.setString('role', userData['role'] ?? '');

//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(
//           builder: (_) => MotherDashboard(
//             userId: user.uid,
//             email: user.email ?? '',
//             bookingData: {},
//           ),
//         ),
//       );
//     } on FirebaseAuthException catch (e) {
//       _showErrorSnackbar(e.message ?? 'Authentication failed');
//     } catch (e) {
//       _showErrorSnackbar("Unexpected error: ${e.toString()}");
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   void _showErrorSnackbar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }

//   void _navigateToForgotPassword() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Theme.of(context).brightness == Brightness.dark ? PBMCTheme.cardColor : Colors.white,
//       body: PBMCTheme.buildBackground(
//         child: SingleChildScrollView(
//           physics: const BouncingScrollPhysics(),
//           padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
//           child: Form(
//             key: _formKey,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 Text('PBMC',
//                     textAlign: TextAlign.center,
//                     style: GoogleFonts.greatVibes(
//                       fontSize: 64.sp,
//                       color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//                     )),
//                 SizedBox(height: 8.h),
//                 Text('Welcome Back',
//                     textAlign: TextAlign.center,
//                     style: GoogleFonts.poppins(
//                       color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//                       fontSize: 18.sp,
//                       fontWeight: FontWeight.w500,
//                     )),
//                 SizedBox(height: 40.h),
//                 _buildEmailField(),
//                 SizedBox(height: 16.h),
//                 _buildPasswordField(),
//                 SizedBox(height: 8.h),
//                 Row(
//                   children: [
//                     Checkbox(
//                       value: _rememberMe,
//                       onChanged: (value) => setState(() => _rememberMe = value ?? false),
//                       activeColor: const Color(0xFF8B6BB1),
//                       checkcolor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//                       materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//                     ),
//                     Text("Remember me",
//                         style: GoogleFonts.poppins(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87, fontSize: 14.sp)),
//                     const Spacer(),
//                     GestureDetector(
//                       onTap: _navigateToForgotPassword,
//                       child: Text("Forgot password?",
//                           style: GoogleFonts.poppins(
//                             color: const Color(0xFF8B6BB1),
//                             fontSize: 14.sp,
//                             fontWeight: FontWeight.w500,
//                           )),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: 24.h),
//                 ElevatedButton(
//                   onPressed: _isLoading ? null : _login,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF8B6BB1),
//                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
//                     padding: EdgeInsets.symmetric(vertical: 16.h),
//                     elevation: 2,
//                   ),
//                   child: _isLoading
//                       ? SizedBox(
//                       width: 24.w,
//                       height: 24.h,
//                       child: const CircularProgressIndicator(
//                         strokeWidth: 3,
//                         color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//                       ))
//                       : Text("SIGN IN",
//                       style: GoogleFonts.poppins(
//                         color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//                         fontSize: 16.sp,
//                         fontWeight: FontWeight.bold,
//                       )),
//                 ),
//                 SizedBox(height: 24.h),
//                 Row(children: [
//                   Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
//                   Padding(
//                     padding: EdgeInsets.symmetric(horizontal: 12.w),
//                     child: Text("Or continue with",
//                         style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp)),
//                   ),
//                   Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
//                 ]),
//                 SizedBox(height: 24.h),
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     _buildSocialButton(Icons.facebook, Colors.blue),
//                     SizedBox(width: 20.w),
//                     _buildSocialButton(Icons.email, Colors.red),
//                   ],
//                 ),
//                 SizedBox(height: 40.h),
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text("Don't have an account?",
//                         style: GoogleFonts.poppins(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87, fontSize: 14.sp)),
//                     SizedBox(width: 4.w),
//                     GestureDetector(
//                       onTap: () => Navigator.push(
//                         context,
//                         MaterialPageRoute(builder: (_) => const SignUpScreen()),
//                       ),
//                       child: Text("Sign up",
//                           style: GoogleFonts.poppins(
//                             color: const Color(0xFF8B6BB1),
//                             fontWeight: FontWeight.bold,
//                             fontSize: 14.sp,
//                             decoration: TextDecoration.underline,
//                           )),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildEmailField() {
//     return TextFormField(
//       controller: _emailController,
//       keyboardType: TextInputType.emailAddress,
//       style: TextStyle(color: Colors.black, fontSize: 14.sp),
//       decoration: InputDecoration(
//         hintText: "Email address",
//         filled: true,
//         fillcolor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//         contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
//       ),
//       validator: (value) {
//         if (value == null || value.isEmpty) return 'Please enter your email';
//         if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) return 'Enter a valid email';
//         return null;
//       },
//     );
//   }

//   Widget _buildPasswordField() {
//     return TextFormField(
//       controller: _passwordController,
//       obscureText: _obscureText,
//       style: TextStyle(color: Colors.black, fontSize: 14.sp),
//       decoration: InputDecoration(
//         hintText: "Password",
//         filled: true,
//         fillcolor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//         suffixIcon: IconButton(
//           icon: Icon(_obscureText ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
//           onPressed: () => setState(() => _obscureText = !_obscureText),
//         ),
//         contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
//       ),
//       validator: (value) {
//         if (value == null || value.isEmpty) return 'Please enter your password';
//         if (value.length < 6) return 'Password must be at least 6 characters';
//         return null;
//       },
//     );
//   }

//   Widget _buildSocialButton(IconData icon, Color color) {
//     return InkWell(
//       onTap: () {},
//       borderRadius: BorderRadius.circular(24.r),
//       child: Container(
//         width: 48.w,
//         height: 48.h,
//         decoration: BoxDecoration(
//           color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
//           borderRadius: BorderRadius.circular(24.r),
//         ),
//         child: Icon(icon, color: color, size: 24.sp),
//       ),
//     );
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/utils/fcm_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../Navigation/Mothernavbar.dart';
import 'doctorForgetPass.dart';
import 'signup.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _obscureText = true;
  bool _isLoading = false;
  bool _rememberMe = false;

  // Theme Colors
  final Color primaryColor = PBMCTheme.motherPrimary;
  final Color secondaryColor = PBMCTheme.motherSecondary;
  final Color accentColor = PBMCTheme.motherAccent;
  final Color pinkAccent = PBMCTheme.motherAccent;
  final Color darkPrimary = PBMCTheme.motherDark;
  final Color darkSecondary = PBMCTheme.motherSecondary;
  final Color darkAccent = PBMCTheme.motherSecondary;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remembered = prefs.getBool('rememberMe') ?? false;
    if (remembered) {
      setState(() {
        _rememberMe = true;
        _emailController.text = prefs.getString('rememberedEmail') ?? '';
        _passwordController.text = prefs.getString('rememberedPassword') ?? '';
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;
      if (user == null) {
        _showErrorSnackbar("Login failed. Try again.");
        return;
      }

      // Check if email is verified
      if (!user.emailVerified) {
        _showEmailVerificationDialog(user);
        await FirebaseAuth.instance.signOut();
        return;
      }

      // Save remember me preferences
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setBool('rememberMe', true);
        await prefs.setString('rememberedEmail', _emailController.text.trim());
        await prefs.setString('rememberedPassword', _passwordController.text);
      } else {
        await prefs.setBool('rememberMe', false);
        await prefs.remove('rememberedEmail');
        await prefs.remove('rememberedPassword');
      }

      // Save FCM token for mother after login
      await FcmUtils.saveToken(roleCollection: 'users');

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = doc.data();

      if (userData == null) {
        _showErrorSnackbar("User data not found.");
        return;
      }

      await prefs.setString('userId', user.uid);
      await prefs.setString('userEmail', user.email ?? '');
      await prefs.setString('role', userData['role'] ?? '');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MotherDashboard(
            userId: user.uid,
            email: user.email ?? '',
            bookingData: {},
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      _showErrorSnackbar(e.message ?? 'Authentication failed');
    } catch (e) {
      _showErrorSnackbar("Unexpected error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEmailVerificationDialog(User user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PBMCTheme.cardColor
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Row(
          children: [
            Icon(
              Icons.email_outlined,
              color: PBMCTheme.motherPrimary,
              size: 24.sp,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                'Email Not Verified',
                style: GoogleFonts.poppins(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Please verify your email address (${user.email}) before logging in. Check your inbox for the verification link.',
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OK',
              style: GoogleFonts.poppins(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await user.sendEmailVerification();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Verification email sent! Please check your inbox.',
                      style: GoogleFonts.poppins(),
                    ),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                _showErrorSnackbar('Failed to send verification email: $e');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B6BB1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              'Resend Email',
              style: GoogleFonts.poppins(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
    );
  }

  // Create or update Firestore user record after social login
  Future<void> _createOrUpdateUserFromAuth(User user) async {
    String firstName = '';
    String lastName = '';

    if (user.displayName != null) {
      final nameParts = user.displayName!.split(' ');
      firstName = nameParts.first;
      if (nameParts.length > 1) {
        lastName = nameParts.sublist(1).join(' ');
      }
    }

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'firstName': firstName,
      'lastName': lastName,
      'email': user.email ?? '',
      'phone': user.phoneNumber ?? '',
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

        // Save FCM token for mother after login
        await FcmUtils.saveToken(roleCollection: 'users');

        // Save user preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userId', user.uid);
        await prefs.setString('userEmail', user.email ?? '');
        await prefs.setString('role', 'mother');

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MotherDashboard(
              userId: user.uid,
              email: user.email ?? '',
              bookingData: {},
            ),
          ),
        );
      }
    } catch (e) {
      _showErrorSnackbar('Google sign-in failed: $e');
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

        // Save FCM token for mother after login
        await FcmUtils.saveToken(roleCollection: 'users');

        // Save user preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userId', user.uid);
        await prefs.setString('userEmail', user.email ?? '');
        await prefs.setString('role', 'mother');

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MotherDashboard(
              userId: user.uid,
              email: user.email ?? '',
              bookingData: {},
            ),
          ),
        );
      }
    } catch (e) {
      _showErrorSnackbar('Facebook sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithPhone() async {
    // First, prompt user for phone number
    final phoneController = TextEditingController();
    final phoneEntered = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          'Enter Phone Number',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            hintText: '+1 234 567 8900',
            hintStyle: GoogleFonts.poppins(),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.motherPrimary,
            ),
            child: Text('Continue', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );

    if (phoneEntered != true || phoneController.text.trim().isEmpty) {
      return; // User canceled or didn't enter a phone number
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneController.text.trim(),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-retrieval or instant validation
          final userCredential = await FirebaseAuth.instance
              .signInWithCredential(credential);
          final user = userCredential.user;
          if (user != null) {
            await _createOrUpdateUserFromAuth(user);

            // Save FCM token for mother after login
            await FcmUtils.saveToken(roleCollection: 'users');

            // Save user preferences
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('userId', user.uid);
            await prefs.setString('userEmail', user.email ?? '');
            await prefs.setString('role', 'mother');

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MotherDashboard(
                  userId: user.uid,
                  email: user.email ?? '',
                  bookingData: {},
                ),
              ),
            );
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _showErrorSnackbar('Phone verification failed: ${e.message}');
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

              // Save FCM token for mother after login
              await FcmUtils.saveToken(roleCollection: 'users');

              // Save user preferences
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('userId', user.uid);
              await prefs.setString('userEmail', user.email ?? '');
              await prefs.setString('role', 'mother');

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => MotherDashboard(
                    userId: user.uid,
                    email: user.email ?? '',
                    bookingData: {},
                  ),
                ),
              );
            }
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      _showErrorSnackbar('Phone sign-in failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? PBMCTheme.cardColor
          : Colors.white,
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Section
                SizedBox(height: 40.h),
                Text(
                  'PBMC',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.greatVibes(
                    fontSize: 56.sp,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Welcome Back',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: PBMCTheme.motherTextPrimary,
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Sign in to continue',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: PBMCTheme.motherTextSecondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 40.h),

                // Email Field
                _buildCleanEmailField(),
                SizedBox(height: 16.h),

                // Password Field
                _buildCleanPasswordField(),
                SizedBox(height: 16.h),

                // Remember Me & Forgot Password
                Row(
                  children: [
                    Container(
                      width: 20.w,
                      height: 20.h,
                      child: Checkbox(
                        value: _rememberMe,
                        onChanged: (value) =>
                            setState(() => _rememberMe = value ?? false),
                        activeColor: PBMCTheme.motherPrimary,
                        checkColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                        side: BorderSide(color: Colors.white.withOpacity(0.7)),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      "Remember me",
                      style: GoogleFonts.poppins(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _navigateToForgotPassword,
                      child: Text(
                        "Forgot password?",
                        style: GoogleFonts.poppins(
                          color: PBMCTheme.motherPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),

                // Sign In Button
                SizedBox(
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.motherPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20.w,
                            height: 20.h,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                          )
                        : Text(
                            "Sign In",
                            style: GoogleFonts.poppins(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                SizedBox(height: 32.h),

                // Divider
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: Colors.white.withOpacity(0.3),
                        thickness: 1,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        "or continue with",
                        style: GoogleFonts.poppins(
                          color: Colors.white70,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: Colors.white.withOpacity(0.3),
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),

                // Social Buttons - Stacked vertically
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSocialButton(
                      icon: FontAwesomeIcons.google,
                      label: 'Continue with Google',
                      onPressed: _isLoading ? null : _signInWithGoogle,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    ),
                    SizedBox(height: 12.h),
                    _buildSocialButton(
                      icon: FontAwesomeIcons.facebook,
                      label: 'Continue with Facebook',
                      onPressed: _isLoading ? null : _signInWithFacebook,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    ),
                    SizedBox(height: 12.h),
                    _buildSocialButton(
                      icon: FontAwesomeIcons.phone,
                      label: 'Continue with Phone',
                      onPressed: _isLoading ? null : _signInWithPhone,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    ),
                  ],
                ),
                SizedBox(height: 32.h),

                // Sign Up Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: GoogleFonts.poppins(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                        fontSize: 14.sp,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      ),
                      child: Text(
                        "Sign up",
                        style: GoogleFonts.poppins(
                          color: PBMCTheme.motherPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCleanEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Email",
          style: GoogleFonts.poppins(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            borderRadius: BorderRadius.circular(8.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.poppins(color: Colors.black87, fontSize: 15.sp),
            decoration: InputDecoration(
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : const Color.fromARGB(221, 252, 252, 252),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 14.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide(
                  color: PBMCTheme.motherPrimary,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: const BorderSide(color: Colors.redAccent, width: 2),
              ),
              hintText: "Enter your email",
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey[600],
                fontSize: 15.sp,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty)
                return 'Please enter your email';
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value))
                return 'Enter a valid email';
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCleanPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Password",
          style: GoogleFonts.poppins(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            borderRadius: BorderRadius.circular(8.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextFormField(
            controller: _passwordController,
            obscureText: _obscureText,
            style: GoogleFonts.poppins(color: Colors.black87, fontSize: 15.sp),
            decoration: InputDecoration(
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : const Color.fromARGB(221, 252, 252, 252),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 14.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide(
                  color: PBMCTheme.motherPrimary,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: const BorderSide(color: Colors.redAccent, width: 2),
              ),
              hintText: "Enter your password",
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey[600],
                fontSize: 15.sp,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey[600],
                  size: 20.sp,
                ),
                onPressed: () => setState(() => _obscureText = !_obscureText),
                padding: EdgeInsets.only(right: 8.w),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty)
                return 'Please enter your password';
              if (value.length < 6)
                return 'Password must be at least 6 characters';
              return null;
            },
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
      height: 44.h,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: color,
          side: BorderSide(color: Colors.white.withOpacity(0.3), width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.r),
          ),
          padding: EdgeInsets.symmetric(horizontal: 12.w),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(icon, size: 16.sp, color: color),
            SizedBox(width: 8.w),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
