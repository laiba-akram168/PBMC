import 'package:flutter/material.dart';
import 'package:flutter/animation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shimmer/shimmer.dart';
import '../../../constants/pbmc_theme.dart';
import '../Blogs/Blogs.dart';
import '../Health_checkin/Dashboard.dart';
import '../caretaker/hire_caretaker.dart';
import '../recovery/NutritionList.dart';
import 'ChatbotScreen.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isDarkMode = false;
  int _waterIntake = 5;
  final int _waterGoal = 8;
  bool _isLoading = true;

  // Theme colors
  final Color primaryColor = PBMCTheme.primaryColor;
  final Color secondaryColor = PBMCTheme.secondaryColor;
  final Color accentColor = PBMCTheme.accentColor;
  final Color pinkAccent = const Color(0xFFC29BD3);
  final Color darkPrimary = const Color(0xFF2A1E33);
  final Color darkSecondary = const Color(0xFF4A3B5A);
  final Color darkAccent = const Color(0xFF362847);

  String? _motherName;
  int? _postpartumDays;
  double _recoveryProgress = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: const Interval(0, 0.5, curve: Curves.easeInOut),
        )
    );

        _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutQuart,
      ),
    );

    _animationController.forward();
    _loadMotherProfile();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadMotherProfile() async {
    try {
      setState(() => _isLoading = true);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(uid)
          .get();

      if (!doc.exists) return;
      final data = doc.data()!;

      final String? name = (data['name'] as String?)?.trim();
      final DateTime? deliveryDate = _extractDate(data['deliveryDate']);

      int? days;
      double progress = 0;
      if (deliveryDate != null) {
        days = _daysSince(deliveryDate);
        progress = (days / 42).clamp(0, 1).toDouble();
      }

      await Future.delayed(const Duration(milliseconds: 500)); // Simulate loading

      if (!mounted) return;
      setState(() {
        _motherName = (name != null && name.isNotEmpty) ? name : null;
        _postpartumDays = days;
        _recoveryProgress = progress;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('loadMotherProfile error: $e');
      setState(() => _isLoading = false);
    }
  }

  DateTime? _extractDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String && v.isNotEmpty) {
      try { return DateTime.parse(v); } catch (_) {}
    }
    return null;
  }

  int _daysSince(DateTime start) {
    final s = DateTime(start.year, start.month, start.day);
    final n = DateTime.now();
    final t = DateTime(n.year, n.month, n.day);
    final d = t.difference(s).inDays + 1;
    return d < 1 ? 1 : d;
  }

  void _toggleDarkMode() {
    setState(() => _isDarkMode = !_isDarkMode);
  }

  void _incrementWater() {
    if (_waterIntake < _waterGoal) {
      setState(() => _waterIntake++);
    }
  }

  void _decrementWater() {
    if (_waterIntake > 0) {
      setState(() => _waterIntake--);
    }
  }

  Color _getBackgroundColor() => _isDarkMode ? darkPrimary : PBMCTheme.cardColor;
  Color _getCardColor() => _isDarkMode ? darkSecondary : Colors.white;
  Color _getTextColor() => _isDarkMode ? Colors.white : Colors.black;

  TextStyle _titleStyle() => TextStyle(
    fontSize: 22.sp,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: Column(
            key: ValueKey<bool>(_isLoading),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome back,",
                style: TextStyle(fontSize: 16.sp, color: Colors.white.withOpacity(0.8)),
              ),
              _isLoading
                  ? Shimmer.fromColors(
                baseColor: Colors.white.withOpacity(0.3),
                highlightColor: Colors.white,
                child: Container(
                  width: 120.w,
                  height: 24.h,
                  color: Colors.white,
                ),
              )
                  : Text(
                "${_motherName ?? 'Laiba'} 👩‍🍼",
                style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white
                ),
              ),
            ],
          ),
        ),
        actions: [
        ScaleTransition(
        scale: _scaleAnimation,
        child: IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Icon(
              _isDarkMode ? Icons.light_mode : Icons.dark_mode,
              key: ValueKey<bool>(_isDarkMode),
            ),
          ),
          onPressed: _toggleDarkMode,
          color: Colors.white,
        ),
      ),
      SlideTransition(
          position: _slideAnimation,
          child: IconButton(
            icon: const Icon(Icons.smart_toy),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatbotScreen()),
            ),
          ),
      )
        ],
      backgroundColor: PBMCTheme.cardColor,
      elevation: 0,
      shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(20),
    ),
    ),
    ),
    body: PBMCTheme.buildBackground(
    child: FadeTransition(
    opacity: _fadeAnimation,
    child: Padding(
    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
    child: Column(
    children: [
    Expanded(
    child: SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    padding: EdgeInsets.only(bottom: 70.h),
    child: Column(
    children: [
    _healthStatusCard(),
    SizedBox(height: 16.h),
    _hydrationTracker(),
    SizedBox(height: 16.h),
    Text("Quick Actions", style: _titleStyle()),
    SizedBox(height: 12.h),
    _quickActionsGrid(),
    SizedBox(height: 16.h),
    _appointmentsSection(),
    ],
    ),
    ),
    ),
    ],
    ),
    ),
    ),
    ),
    );
  }

  Widget _healthStatusCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [secondaryColor, primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4)
          )
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Your Recovery Status",
                  style: TextStyle(
                      fontSize: 16.sp,
                      color: Colors.white,
                      fontWeight: FontWeight.bold
                  ),
                ),
                SizedBox(height: 8.h),
                _isLoading
                    ? Shimmer.fromColors(
                  baseColor: Colors.white.withOpacity(0.3),
                  highlightColor: Colors.white,
                  child: Container(
                    width: 150.w,
                    height: 16.h,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  _postpartumDays == null
                      ? "Day – Postpartum"
                      : "Day $_postpartumDays Postpartum",
                  style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white.withOpacity(0.9)
                  ),
                ),
                SizedBox(height: 16.h),
                _isLoading
                    ? LinearProgressIndicator(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(pinkAccent),
                  minHeight: 8.h,
                  borderRadius: BorderRadius.circular(4.r),
                )
                    : AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return LinearProgressIndicator(
                      value: _recoveryProgress * _animationController.value,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(pinkAccent),
                      minHeight: 8.h,
                      borderRadius: BorderRadius.circular(4.r),
                    );
                  },
                ),
                SizedBox(height: 8.h),
                _isLoading
                    ? Shimmer.fromColors(
                  baseColor: Colors.white.withOpacity(0.3),
                  highlightColor: Colors.white,
                  child: Container(
                    width: 120.w,
                    height: 12.h,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  _postpartumDays == null
                      ? "Loading recovery progress…"
                      : "${(_recoveryProgress * 100).round()}% recovery progress",
                  style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withOpacity(0.8)
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 16.w),
          ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle
              ),
              child: Icon(
                  Icons.favorite,
                  color: Colors.white,
                  size: 32.sp
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hydrationTracker() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: _getCardColor(),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black12,
              blurRadius: 8.r,
              offset: const Offset(0, 4)
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Hydration Tracker",
            style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: _getTextColor()
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: _decrementWater,
                child: Icon(
                    Icons.remove_circle_outline,
                    color: secondaryColor,
                    size: 32.sp
                ),
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150.w,
                    height: 150.w,
                    child: AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return CircularProgressIndicator(
                          value: (_waterIntake / _waterGoal) * _animationController.value,
                          backgroundColor: _isDarkMode ? darkAccent : accentColor,
                          valueColor: AlwaysStoppedAnimation(const Color(0xFF64B5F6)),
                          strokeWidth: 12,
                        );
                      },
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedCountup(
                        begin: 0,
                        end: _waterIntake.toDouble(),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, value) => Text(
                          "${value.toInt()}",
                          style: TextStyle(
                              fontSize: 36.sp,
                              fontWeight: FontWeight.bold,
                              color: _getTextColor()
                          ),
                        ),
                      ),
                      Text(
                        "glasses",
                        style: TextStyle(
                            fontSize: 14.sp,
                            color: _getTextColor()
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: _incrementWater,
                child: Icon(
                    Icons.add_circle_outline,
                    color: secondaryColor,
                    size: 32.sp
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Center(
            child: Text(
              "Goal: $_waterGoal glasses",
              style: TextStyle(
                  fontSize: 14.sp,
                  color: _getTextColor().withOpacity(0.7)
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _quickActionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.2,
      crossAxisSpacing: 16.w,
      mainAxisSpacing: 16.h,
      children: [
        _actionCard(Icons.favorite, "Recovery Plan", const Color(0xFFDD4F8A), () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => NutritionistListScreen(),
              transitionsBuilder: (_, animation, __, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          );
        }),
        _actionCard(Icons.medical_services, "Health Check-in", const Color(0xFF425E9A), () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => DailyHealthDashboard(),
              transitionsBuilder: (_, animation, __, child) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
            ),
          );
        }),
        _actionCard(Icons.people, "Caretaker", const Color(0xFF4BA869), () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const FindCaretakerScreen(),
              transitionsBuilder: (_, animation, __, child) {
                return ScaleTransition(
                  scale: animation,
                  child: child,
                );
              },
            ),
          );
        }),
        _actionCard(Icons.note_add, "Blogs", const Color(0xFFB39564), () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => BlogApp(),
              transitionsBuilder: (_, animation, __, child) {
                return RotationTransition(
                  turns: Tween<double>(
                    begin: 0.5,
                    end: 1,
                  ).animate(animation),
                  child: child,
                );
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _actionCard(IconData icon, String title, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _getCardColor(),
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 8.r,
                offset: const Offset(0, 4)
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle
              ),
              child: Icon(
                  icon,
                  color: color.withOpacity(0.8),
                  size: 28.sp
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: _getTextColor()
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appointmentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
      Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Upcoming Appointments", style: _titleStyle()),
        AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _isLoading
                ? Shimmer.fromColors(
              baseColor: Colors.white.withOpacity(0.3),
              highlightColor: Colors.white,
              child: Container(
                width: 60.w,
                height: 16.h,
                color: Colors.white,
              ),
            )
                : TextButton(
              onPressed: () {},
              child: Text(
                "View All",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ),
        )
      ]
        ),
        SizedBox(height: 12.h),
        _appointmentCard(
          "Dr. Emily Carter",
          "Obstetrician",
          "Mon, 10:00 AM",
          Icons.female,
          isFirst: true,
        ),
        SizedBox(height: 12.h),
        _appointmentCard(
          "Dr. Sarah Johnson",
          "Pediatrician",
          "Wed, 2:00 PM",
          Icons.medical_services,
        ),
      ],
    );
  }

  Widget _appointmentCard(String name, String specialty, String time, IconData icon, {bool isFirst = false}) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(isFirst ? -1 : 1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _animationController,
        curve: Interval(isFirst ? 0.6 : 0.7, 1, curve: Curves.easeOutBack),
      )),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: _getCardColor(),
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 6.r,
                offset: const Offset(0, 3)
            )
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                  color: pinkAccent.withOpacity(0.3),
                  shape: BoxShape.circle
              ),
              child: Icon(
                  icon,
                  color: primaryColor,
                  size: 24.sp
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: _getTextColor()
                    ),
                  ),
                  Text(
                    specialty,
                    style: TextStyle(
                        fontSize: 12.sp,
                        color: _isDarkMode
                            ? Colors.white.withOpacity(0.7)
                            : Colors.grey[600]
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20.r)
              ),
              child: Text(
                time,
                style: TextStyle(
                    fontSize: 12.sp,
                    color: primaryColor,
                    fontWeight: FontWeight.bold
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedCountup extends ImplicitlyAnimatedWidget {
  final double begin;
  final double end;
  final Widget Function(BuildContext, double) builder;
  final Curve curve;

  const AnimatedCountup({
    super.key,
    required this.begin,
    required this.end,
    required this.builder,
    required super.duration,
    this.curve = Curves.linear,
  });

  @override
  ImplicitlyAnimatedWidgetState<AnimatedCountup> createState() => _AnimatedCountupState();
}

class _AnimatedCountupState extends AnimatedWidgetBaseState<AnimatedCountup> {
  Tween<double>? _value;

  @override
  void initState() {
    super.initState();
    _value = Tween<double>(begin: widget.begin, end: widget.end);
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _value = visitor(_value, widget.end, (dynamic value) => Tween<double>(begin: value as double)) as Tween<double>;
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value!.evaluate(animation));
  }
}