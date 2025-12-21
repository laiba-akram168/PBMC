import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/Authentications/login.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Navigation/doctorNavBar.dart';
import '../Navigation/p_docNavbar.dart';
import '../Navigation/Mothernavbar.dart';
import '../../constants/pbmc_theme.dart';
import 'onboarding/RoleSelection.dart';
import 'onboarding/onboarding.dart';
import 'onboarding/onboarding1.dart';
import 'onboarding/onboarding2.dart';
import 'onboarding/onboarding3.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _boot();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> saveUserToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'fcmToken': token,
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> _boot() async {
    await Future.delayed(const Duration(seconds: 3));
    // Remove native splash screen now that app splash is ready
    FlutterNativeSplash.remove();
    try {
      final prefs = await SharedPreferences.getInstance();

      final hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
      if (!hasSeenOnboarding) {
        _goTo(
          OnboardingFlow(
            onFinished: () async {
              await prefs.setBool('hasSeenOnboarding', true);
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => DSignInScreen()),
              );
            },
          ),
        );
        return;
      }

      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null) {
        _goTo(RoleSelection());
        return;
      }

      final cachedRole = (prefs.getString('role') ?? '').toLowerCase();
      if (cachedRole == 'psychiatrist') {
        _goTo(pDoctorNavBar());
        return;
      } else if (cachedRole == 'doctor') {
        _goTo(const DoctorNavBar());
        return;
      } else if (cachedRole == 'mother') {
        final userId = prefs.getString('userId') ?? authUser.uid;
        final userEmail = prefs.getString('userEmail') ?? authUser.email ?? '';
        _goTo(
          MotherDashboard(userId: userId, email: userEmail, bookingData: {}),
        );
        return;
      }

      final uid = authUser.uid;

      final psychSnap = await FirebaseFirestore.instance
          .collection('psychiatrist')
          .doc(uid)
          .get();
      if (psychSnap.exists) {
        final role = (psychSnap.data()?['role'] ?? 'psychiatrist')
            .toString()
            .toLowerCase();
        if (role == 'psychiatrist') {
          await prefs.setString('role', 'psychiatrist');
          await prefs.setString('doctorId', psychSnap.id);
          await prefs.setString(
            'doctorName',
            (psychSnap.data()?['name'] ?? '').toString(),
          );
          _goTo(pDoctorNavBar());
          return;
        }
      }

      final docSnap = await FirebaseFirestore.instance
          .collection('Doctors')
          .doc(uid)
          .get();
      if (docSnap.exists) {
        final role = (docSnap.data()?['role'] ?? 'doctor')
            .toString()
            .toLowerCase();
        if (role == 'doctor') {
          await prefs.setString('role', 'doctor');
          await prefs.setString('doctorId', docSnap.id);
          await prefs.setString(
            'doctorName',
            (docSnap.data()?['name'] ?? '').toString(),
          );
          _goTo(const DoctorNavBar());
          return;
        }
      }

      // Check for mother users
      final motherSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (motherSnap.exists) {
        final role = (motherSnap.data()?['role'] ?? 'mother')
            .toString()
            .toLowerCase();
        if (role == 'mother') {
          await prefs.setString('role', 'mother');
          await prefs.setString('userId', uid);
          await prefs.setString('userEmail', authUser.email ?? '');
          _goTo(
            MotherDashboard(
              userId: uid,
              email: authUser.email ?? '',
              bookingData: {},
            ),
          );
          return;
        }
      }

      await FirebaseAuth.instance.signOut();
      await prefs.clear();
      _goTo(RoleSelection());
    } catch (_) {
      _goTo(RoleSelection());
    }
  }

  void _goTo(Widget page) {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    // Simple animated splash using the existing controller and fade animation
    return Scaffold(
      body: Stack(
        children: [
          // Mint & Sage Green Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF0F9F4), Color(0xFFE1F5E8)],
              ),
            ),
          ),
          // Content
          FadeTransition(
            opacity: _fade,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _controller.drive(Tween(begin: 0.9, end: 1.0)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Image.asset(
                        'assets/splash/logo.jpg',
                        width: 140,
                        height: 140,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const CircularProgressIndicator(color: Color(0xFF7CB8A5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingFlow extends StatefulWidget {
  final Future<void> Function() onFinished;
  const OnboardingFlow({super.key, required this.onFinished});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _controller = PageController();
  int _index = 0;

  final _pages = [SplashScreen1(), Onboarding1(), Onboarding2(), Onboarding3()];
  bool get _isLast => _index == _pages.length - 1;

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finish() async {
    await widget.onFinished();
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => RoleSelection()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SplashScreen1()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Mint & Sage Green Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF0F9F4), Color(0xFFE1F5E8)],
              ),
            ),
          ),
          // Content
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: Color(0xFF7CB8A5)),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemCount: _pages.length,
                    itemBuilder: (_, i) => _pages[i],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      height: 8,
                      width: _index == i ? 22 : 8,
                      decoration: BoxDecoration(
                        color: Color.fromRGBO(
                          124,
                          184,
                          165,
                          _index == i ? 0.95 : 0.55,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7CB8A5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isLast ? 'Get Started' : 'Next',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
