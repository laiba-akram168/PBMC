// lib/Screens/Mother side/auth/doctorSignIn.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;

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

  Widget _emailField() {
    return TextFormField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      style: TextStyle(color: Colors.black, fontSize: 14.sp),
      decoration: _inputDecoration(hint: "Email address"),
      validator: (v) {
        final value = v?.trim() ?? '';
        if (value.isEmpty) return 'Please enter your email';
        // FIX: removed stray space; allow TLDs >4 chars
        final ok = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$').hasMatch(value);
        return ok ? null : 'Please enter a valid email';
      },
    );
  }

  Widget _passwordField() {
    return TextFormField(
      controller: _password,
      obscureText: _obscure,
      style: TextStyle(color: Colors.black, fontSize: 14.sp),
      decoration: _inputDecoration(
        hint: "Password",
        suffix: IconButton(
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility,
              color: Colors.grey, size: 20.sp),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Please enter your password';
        if (v.length < 6) return 'Password must be at least 6 characters';
        return null;
      },
    );
  }

  InputDecoration _inputDecoration({required String hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 14.sp),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      suffixIcon: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Color(0xFF8B6BB1), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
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
          .collection('psychiatrist') // ensure exact collection name in Firestore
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
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => pDoctorNavBar()));
          return;
        }
      }

      final docSnap =
      await FirebaseFirestore.instance.collection('Doctors').doc(uid).get();

      final userData = docSnap.data();
      if (userData != null &&
          (userData['role'] ?? '').toString().toLowerCase() == 'doctor') {
        await prefs.setString('role', 'doctor');
        await prefs.setString('doctorId', docSnap.id);
        await prefs.setString('doctorName', (userData['name'] ?? '').toString());
        if (!mounted) return;
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const DoctorNavBar()));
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

  // ---------- UI ----------
  Widget _socialBtn(IconData icon, Color color) {
    return InkWell(
      onTap: () {}, // TODO: wire social login if needed
      borderRadius: BorderRadius.circular(24.r),
      child: Container(
        width: 48.w,
        height: 48.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: const [
            BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.1), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(icon, color: color, size: 24.sp),
      ),
    );
  }

  void _toForgot() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: PBMCTheme.buildBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Text('PBMC',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.greatVibes(
                      textStyle: TextStyle(fontSize: 64.sp, color: Colors.white),
                    )),
                SizedBox(height: 8.h),
                Text('Welcome Back',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.w500)),
                SizedBox(height: 40.h),

                _emailField(),
                SizedBox(height: 16.h),
                _passwordField(),
                SizedBox(height: 8.h),

                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (v) => setState(() => _rememberMe = v ?? false),
                      activeColor: const Color(0xFF8B6BB1),
                      checkColor: Colors.white,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    Text("Remember me",
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.sp)),
                    const Spacer(),
                    GestureDetector(
                        onTap: _toForgot,
                        child: Text("Forgot password?",
                            style: GoogleFonts.poppins(
                                color: const Color(0xFF8B6BB1),
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w500))),
                  ],
                ),
                SizedBox(height: 24.h),

                ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B6BB1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    elevation: 2,
                  ),
                  child: _loading
                      ? SizedBox(
                    width: 24.w,
                    height: 24.h,
                    child: const CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                  )
                      : Text("SIGN IN",
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5)),
                ),
                SizedBox(height: 24.h),

                Row(children: [
                  const Expanded(child: Divider(color: Color.fromRGBO(255, 255, 255, 0.3), thickness: 1)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    child: Text("Or continue with",
                        style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp)),
                  ),
                  const Expanded(child: Divider(color: Color.fromRGBO(255, 255, 255, 0.3), thickness: 1)),
                ]),
                SizedBox(height: 24.h),

                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _socialBtn(Icons.facebook, Colors.blue),
                  SizedBox(width: 20.w),
                  _socialBtn(Icons.email, Colors.red),
                ]),
                SizedBox(height: 40.h),

                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text("Don't have an account?",
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.sp)),
                  SizedBox(width: 4.w),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SpecialistRegistrationScreen()),
                      );
                    },
                    child: Text("Sign up",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF8B6BB1),
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        )),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
