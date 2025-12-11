import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _isSending = false;
  bool _isUsingPhone = false;
  bool _otpSent = false;
  bool _otpVerified = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  String? _verificationId;
  String? _userEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password reset email sent to ${_emailController.text.trim()}',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message = 'Error sending email';
      if (e.code == 'user-not-found') message = 'User not found';
      if (e.code == 'invalid-email') message = 'Invalid email address';

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendOTPToPhone() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    if (!phone.startsWith('+')) {
      _showSnackbar(
        'Phone number must include country code (e.g., +92)',
        isError: true,
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      // Extract the phone number without country code for matching
      // e.g., +923344012948 -> 03344012948
      String phoneWithoutCountryCode = phone;
      if (phone.startsWith('+92')) {
        // Remove +92 and add leading 0
        phoneWithoutCountryCode = '0' + phone.substring(3);
      } else if (phone.startsWith('+1')) {
        phoneWithoutCountryCode = phone.substring(2);
      }

      // First, check if user with this phone exists in Firestore
      // Try both formats: with country code and without
      final usersQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', whereIn: [phone, phoneWithoutCountryCode])
          .limit(1)
          .get();

      if (usersQuery.docs.isEmpty) {
        _showSnackbar('No account found with this phone number', isError: true);
        setState(() => _isSending = false);
        return;
      }

      _userEmail = usersQuery.docs.first.data()['email'];

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification (Android only)
          setState(() {
            _otpSent = true;
            _otpVerified = true;
          });
        },
        verificationFailed: (FirebaseAuthException e) {
          _showSnackbar(
            'Phone verification failed: ${e.message}',
            isError: true,
          );
          setState(() => _isSending = false);
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _otpSent = true;
            _isSending = false;
          });
          _showSnackbar('OTP sent to $phone', isError: false);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      _showSnackbar('Error: ${e.toString()}', isError: true);
      setState(() => _isSending = false);
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpController.text.trim().isEmpty) {
      _showSnackbar('Please enter the OTP', isError: true);
      return;
    }

    setState(() => _isSending = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otpController.text.trim(),
      );

      // Verify the credential
      await FirebaseAuth.instance.signInWithCredential(credential);

      setState(() {
        _otpVerified = true;
        _isSending = false;
      });

      _showSnackbar('OTP verified successfully!', isError: false);
    } catch (e) {
      _showSnackbar('Invalid OTP. Please try again.', isError: true);
      setState(() => _isSending = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showSnackbar('Passwords do not match', isError: true);
      return;
    }

    setState(() => _isSending = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        // Update password
        await currentUser.updatePassword(_newPasswordController.text);
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;
        _showSnackbar('Password updated successfully!', isError: false);

        // Navigate back to login
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Error updating password';
      if (e.code == 'weak-password') {
        message = 'Password is too weak. Use at least 6 characters';
      } else if (e.code == 'requires-recent-login') {
        message = 'Please try again';
      }
      _showSnackbar(message, isError: true);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showSnackbar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF6F5792),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
        ),
        title: Text(
          "Reset Password",
          style: GoogleFonts.poppins(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Forgot Password?",
                style: GoogleFonts.poppins(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                  fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                _isUsingPhone
                    ? "Enter your phone number to receive an OTP code."
                    : "Enter your email address to receive a password reset link.",
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 14.sp,
                ),
              ),
              SizedBox(height: 32.h),

              // Toggle between Email and Phone
              Row(
                children: [
                  Expanded(
                    child: _buildToggleButton(
                      label: "Email",
                      isSelected: !_isUsingPhone,
                      onTap: () => setState(() {
                        _isUsingPhone = false;
                        _otpSent = false;
                        _otpVerified = false;
                      }),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _buildToggleButton(
                      label: "Phone",
                      isSelected: _isUsingPhone,
                      onTap: () => setState(() {
                        _isUsingPhone = true;
                        _otpSent = false;
                        _otpVerified = false;
                      }),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24.h),

              // Email or Phone Input
              if (!_isUsingPhone) ...[
                _buildEmailField(),
                SizedBox(height: 32.h),
                _buildSubmitButton(
                  label: "Send Reset Email",
                  onPressed: _sendResetEmail,
                ),
              ] else ...[
                // Phone Number Flow
                if (!_otpSent) ...[
                  _buildPhoneField(),
                  SizedBox(height: 32.h),
                  _buildSubmitButton(
                    label: "Send OTP",
                    onPressed: _sendOTPToPhone,
                  ),
                ] else if (!_otpVerified) ...[
                  _buildPhoneField(),
                  SizedBox(height: 16.h),
                  _buildOTPField(),
                  SizedBox(height: 16.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _isSending ? null : _sendOTPToPhone,
                        child: Text(
                          "Resend OTP",
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 14.sp,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  _buildSubmitButton(
                    label: "Verify OTP",
                    onPressed: _verifyOTP,
                  ),
                ] else ...[
                  // Password Reset Fields
                  _buildPasswordField(
                    controller: _newPasswordController,
                    label: "New Password",
                    isHidden: _hidePassword,
                    onToggle: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                  SizedBox(height: 16.h),
                  _buildPasswordField(
                    controller: _confirmPasswordController,
                    label: "Confirm Password",
                    isHidden: _hideConfirmPassword,
                    onToggle: () => setState(
                      () => _hideConfirmPassword = !_hideConfirmPassword,
                    ),
                  ),
                  SizedBox(height: 32.h),
                  _buildSubmitButton(
                    label: "Reset Password",
                    onPressed: _resetPassword,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF9E85C4)
              : Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontSize: 14.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      style: const TextStyle(color: Color.fromARGB(255, 251, 251, 251)),
      decoration: InputDecoration(
        labelText: "Email",
        filled: true,
        iconColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color.fromARGB(221, 10, 10, 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Enter your email';
        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
          return 'Enter a valid email';
        }
        return null;
      },
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      style: const TextStyle(color: Colors.black),
      enabled: !_otpSent,
      decoration: InputDecoration(
        labelText: "Phone Number",
        hintText: "+1 234 567 8900",
        filled: true,
        iconColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black87,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        prefixIcon: const Icon(Icons.phone),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Enter your phone number';
        if (!value.startsWith('+')) return 'Include country code (e.g., +1)';
        return null;
      },
    );
  }

  Widget _buildOTPField() {
    return TextFormField(
      controller: _otpController,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.black),
      maxLength: 6,
      decoration: InputDecoration(
        labelText: "Enter OTP",
        hintText: "123456",
        filled: true,
        iconColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black87,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        prefixIcon: const Icon(Icons.lock),
        counterText: "",
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Enter OTP';
        if (value.length != 6) return 'OTP must be 6 digits';
        return null;
      },
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool isHidden,
    required VoidCallback onToggle,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isHidden,
      style: const TextStyle(color: Color.fromARGB(255, 255, 255, 255)),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        iconColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color.fromARGB(221, 255, 254, 254),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        suffixIcon: IconButton(
          icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
          onPressed: onToggle,
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Enter password';
        if (value.length < 6) return 'Password must be at least 6 characters';
        return null;
      },
    );
  }

  Widget _buildSubmitButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSending ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF9E85C4),
          padding: EdgeInsets.symmetric(vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: _isSending
            ? SizedBox(
                width: 20.w,
                height: 20.h,
                child: CircularProgressIndicator(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : const Color.fromARGB(221, 255, 252, 252),
                  strokeWidth: 2,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.poppins(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : const Color.fromARGB(221, 255, 253, 253),
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
