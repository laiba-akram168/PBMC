// lib/Screens/Mother side/auth/doctorSignIn.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart'
    show SharedPreferences;

import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/Screens/Navigation/doctorNavBar.dart';
import '../../../Navigation/p_docNavbar.dart';
import '../../../Mother side/auth/doctorForgetPass.dart';
import 'doctorRegistration.dart';

class DSignInScreen extends StatefulWidget {
  const DSignInScreen({super.key});
  @override
  State<DSignInScreen> createState() => _DSignInScreenState();
}

class _DSignInScreenState extends State<DSignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _loading = false;
  bool _rememberMe = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // ---------- UI helpers ----------
  void _snack(String msg, {Color color = Colors.deepPurple}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
    );
  }


  // ---------- Auth + FCM ----------
  Future<void> _saveDoctorFcmToken(User user) async {
    try {
      // Ask permission (safe on Android & iOS 13+)
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      // Get token & store once
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;

      await FirebaseFirestore.instance.collection('Doctors').doc(user.uid).set({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // swallow FCM failures; do not block login UX
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final email = _email.text.trim().toLowerCase();
      final password = _password.text;

      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        _snack("Authentication failed. Try again.");
        return;
      }

      // Save FCM token (only once here; removed duplicates)
      await _saveDoctorFcmToken(user);

      // Remember me
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('rememberMe', _rememberMe);
      await prefs.setString('userId', user.uid);
      await prefs.setString('userEmail', email);

      // Role resolution: psychiatrist first, then Doctors
      final uid = user.uid;

      final psychSnap = await FirebaseFirestore.instance
          .collection(
            'psychiatrist',
          ) // ensure exact collection name in Firestore
          .doc(uid)
          .get();

      if (psychSnap.exists) {
        final d = psychSnap.data()!;
        final role = (d['role'] ?? 'psychiatrist').toString().toLowerCase();
        if (role == 'psychiatrist') {
          await prefs.setString('role', 'psychiatrist');
          await prefs.setString('doctorId', psychSnap.id);
          await prefs.setString('doctorName', (d['name'] ?? '').toString());
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => pDoctorNavBar()),
          );
          return;
        }
      }

      final docSnap = await FirebaseFirestore.instance
          .collection('Doctors')
          .doc(uid)
          .get();

      final userData = docSnap.data();
      if (userData != null &&
          (userData['role'] ?? '').toString().toLowerCase() == 'doctor') {
        await prefs.setString('role', 'doctor');
        await prefs.setString('doctorId', docSnap.id);
        await prefs.setString(
          'doctorName',
          (userData['name'] ?? '').toString(),
        );
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DoctorNavBar()),
        );
        return;
      }

      // Optional fallback if you want to allow any signed-in doctor:
      // if (!mounted) return;
      // Navigator.pushReplacement(
      //     context, MaterialPageRoute(builder: (_) => const DoctorNavBar()));
      // return;

      _snack("Profile not found or unauthorized role.");
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          _snack("No account found with this email.");
          break;
        case 'wrong-password':
          _snack("Incorrect password.");
          break;
        case 'invalid-credential':
          _snack("Invalid credentials.");
          break;
        default:
          _snack(e.message ?? "Authentication error.");
      }
    } catch (e) {
      _snack("Unexpected error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> hardLogout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await FirebaseAuth.instance.signOut();
    await prefs.clear();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DSignInScreen()),
      (route) => false,
    );
  }

  void _toForgot() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ForgotPasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.motherCardLight,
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
                    color: PBMCTheme.motherTextPrimary,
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

                _buildCleanEmailField(),
                SizedBox(height: 16.h),
                _buildCleanPasswordField(),
                SizedBox(height: 16.h),

                Row(
                  children: [
                    SizedBox(
                      width: 20.w,
                      height: 20.h,
                      child: Checkbox(
                        value: _rememberMe,
                        onChanged: (v) =>
                            setState(() => _rememberMe = v ?? false),
                        activeColor: PBMCTheme.motherPrimary,
                        checkColor: Colors.white,
                        side: BorderSide(
                          color: PBMCTheme.motherTextSecondary.withOpacity(0.6),
                        ),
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
                        color: PBMCTheme.motherTextSecondary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _toForgot,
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
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.motherPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                    ),
                    child: _loading
                        ? SizedBox(
                            width: 20.w,
                            height: 20.h,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: PBMCTheme.motherTextPrimary,
                            ),
                          )
                        : Text(
                            "Sign In",
                            style: GoogleFonts.poppins(
                              color: PBMCTheme.motherTextPrimary,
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
                        color: PBMCTheme.motherSecondary.withOpacity(0.3),
                        thickness: 1,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        "or continue with",
                        style: GoogleFonts.poppins(
                          color: PBMCTheme.motherTextSecondary,
                          fontSize: 13.sp,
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
                SizedBox(height: 24.h),

                // Social Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSocialButton(Icons.facebook, Colors.blue),
                    SizedBox(width: 20.w),
                    _buildSocialButton(Icons.email, Colors.red),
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
                        color: PBMCTheme.motherTextSecondary,
                        fontSize: 14.sp,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const SpecialistRegistrationScreen(),
                          ),
                        );
                      },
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
            color: PBMCTheme.motherTextPrimary,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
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
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.poppins(
              color: PBMCTheme.motherTextPrimary,
              fontSize: 15.sp,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.motherCardLight,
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
                color: PBMCTheme.motherTextSecondary,
                fontSize: 15.sp,
              ),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty) return 'Please enter your email';
              final ok = RegExp(
                r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$',
              ).hasMatch(value);
              return ok ? null : 'Please enter a valid email';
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
            color: PBMCTheme.motherTextPrimary,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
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
            controller: _password,
            obscureText: _obscure,
            style: GoogleFonts.poppins(
              color: PBMCTheme.motherTextPrimary,
              fontSize: 15.sp,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: PBMCTheme.motherCardLight,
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
                color: PBMCTheme.motherTextSecondary,
                fontSize: 15.sp,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                  color: PBMCTheme.motherTextSecondary,
                  size: 20.sp,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
                padding: EdgeInsets.only(right: 8.w),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please enter your password';
              if (v.length < 6) return 'Password must be at least 6 characters';
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton(IconData icon, Color color) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(24.r),
      child: Container(
        width: 48.w,
        height: 48.h,
        decoration: BoxDecoration(
          color: PBMCTheme.motherCardLight,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: PBMCTheme.motherTextSecondary.withOpacity(0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 24.sp),
      ),
    );
  }
}
