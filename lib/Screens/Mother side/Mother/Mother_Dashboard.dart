import 'package:flutter/material.dart';
import 'package:flutter/animation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/Screens/Mother%20side/caretaker/caretaker_main_screen.dart';
import 'package:pbmc/Screens/Mother%20side/job_requests/mother_job_history_screen.dart';
import 'package:shimmer/shimmer.dart';
import 'package:provider/provider.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import '../Blogs/Blogs.dart';
import '../Health_checkin/Dashboard.dart';
import '../caretaker/hire_caretaker.dart';
import '../recovery/NutritionList.dart';
import 'settings_screen.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  int _waterIntake = 0;
  final int _waterGoal = 8;
  bool _isLoading = true;

  // Theme colors - Using Mother Side Palette
  final Color primaryColor = PBMCTheme.motherPrimary;
  final Color secondaryColor = PBMCTheme.motherSecondary;
  final Color accentColor = PBMCTheme.motherAccent;
  final Color pinkAccent = PBMCTheme.motherAccent;
  final Color darkPrimary = PBMCTheme.motherDark;
  final Color darkSecondary = PBMCTheme.motherSecondary;
  final Color darkAccent = PBMCTheme.motherSecondary;

  String? _motherName;
  int? _postpartumDays;
  double _recoveryProgress = 0;

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _upcomingAppts$;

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
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutQuart,
          ),
        );

    _animationController.forward();
    _loadMotherProfile();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _upcomingAppts$ = FirebaseFirestore.instance
          .collection('appointments')
          .where('motherId', isEqualTo: uid)
          .limit(2)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? <String, dynamic>{},
            toFirestore: (data, _) => data,
          )
          .snapshots()
          .map((snap) {
            final now = DateTime.now();
            final docs = snap.docs.where((d) {
              final m = d.data();
              final status = (m['status'] ?? '').toString().toLowerCase();
              final v = m['scheduledAt'];
              DateTime? when;
              if (v is Timestamp) when = v.toDate();
              if (v is DateTime) when = v;
              return when != null && when.isAfter(now) && status != 'cancelled';
            }).toList();

            docs.sort((a, b) {
              DateTime at = DateTime.fromMillisecondsSinceEpoch(0);
              DateTime bt = DateTime.fromMillisecondsSinceEpoch(0);
              final av = a.data()['scheduledAt'];
              final bv = b.data()['scheduledAt'];
              if (av is Timestamp) {
                at = av.toDate();
              } else if (av is DateTime) {
                at = av;
              }
              if (bv is Timestamp) {
                bt = bv.toDate();
              } else if (bv is DateTime) {
                bt = bv;
              }
              return at.compareTo(bt);
            });

            return docs;
          });
    }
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
      if (uid == null) {
        setState(() => _isLoading = false);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(uid)
          .get();

      if (!doc.exists) {
        setState(() => _isLoading = false);
        return;
      }
      final data = doc.data()!;

      final String? name = (data['name'] as String?)?.trim();
      final DateTime? deliveryDate = _extractDate(data['deliveryDate']);

      int days = 1;
      double progress = 0;
      if (deliveryDate != null) {
        days = _daysSince(deliveryDate);
      } else {
        debugPrint('Warning: deliveryDate not found in mother profile');
        days = 1;
      }

      // Calculate progress based on completed health checkins
      int completedCheckins = 0;
      if (uid != null) {
        try {
          final checkinDocs = await FirebaseFirestore.instance
              .collection('healthCheckins')
              .where('userId', isEqualTo: uid)
              .get();
          completedCheckins = checkinDocs.size;
          // Progress: completed checkins out of expected (1 per day for 42 days)
          progress = (completedCheckins / 42).clamp(0, 1).toDouble();
          debugPrint('Completed health checkins: $completedCheckins');
        } catch (e) {
          debugPrint('Error loading health checkins: $e');
          progress = 0;
        }
      }

      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;
      setState(() {
        _motherName = (name != null && name.isNotEmpty) ? name : null;
        _postpartumDays = days;
        _recoveryProgress = progress;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('loadMotherProfile error: $e');
      if (mounted) {
        setState(() {
          _postpartumDays = 1;
          _recoveryProgress = 0; // No progress without checkins
          _isLoading = false;
        });
      }
    }
  }

  DateTime? _extractDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String && v.isNotEmpty) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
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

  void _incrementWater() {
    if (_waterIntake < _waterGoal) setState(() => _waterIntake++);
  }

  void _decrementWater() {
    if (_waterIntake > 0) setState(() => _waterIntake--);
  }

  Color _getAppBarColor() => PBMCTheme.motherCardLight;

  Color _getCardColor() => Theme.of(context).brightness == Brightness.dark
      ? Colors.white.withOpacity(0.1)
      : PBMCTheme.motherCardLight;
  Color _getTextColor() => PBMCTheme.motherTextPrimary;
  Color _getIconColor() => PBMCTheme.motherSecondary;

  TextStyle _titleStyle() => TextStyle(
    fontSize: 22.sp,
    fontWeight: FontWeight.bold,
    color: _getTextColor(),
  );

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: Column(
                key: ValueKey<bool>(_isLoading),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  Text(
                    "Welcome back,",
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: PBMCTheme.motherTextSecondary.withOpacity(0.7),
                    ),
                  ),
                  if (_isLoading)
                    Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        width: 120.w,
                        height: 24.h,
                        color: Colors.black87,
                      ),
                    )
                  else
                    Text(
                      "${_motherName ?? 'Laiba'} 👩‍🍼",
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.motherTextPrimary,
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
                      Theme.of(context).brightness == Brightness.dark
                          ? Icons.light_mode
                          : Icons.dark_mode,
                      key: ValueKey<bool>(
                        Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  ),
                  onPressed: () {
                    settings.setThemeMode(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'Light'
                          : 'Dark',
                    );
                  },
                  color: _getIconColor(),
                ),
              ),
              SlideTransition(
                position: _slideAnimation,
                child: IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  color: _getIconColor(),
                ),
              ),
            ],
            backgroundColor: _getAppBarColor(),
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(1)),
            ),
          ),
          body: Stack(
            children: [
              // Mother Side Gradient Background
              Container(
                decoration: const BoxDecoration(
                  gradient: PBMCTheme.motherSideGradient,
                ),
              ),
              // Content
              FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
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
            ],
          ),
        );
      },
    );
  }

  Widget _healthStatusCard() {
    return PBMCTheme.slideIn(
      child: PBMCTheme.modernCard(
        padding: EdgeInsets.all(20.w),
        margin: EdgeInsets.zero,
        gradient: LinearGradient(
          colors: [secondaryColor, primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.favorite, color: pinkAccent, size: 20.sp),
                      SizedBox(width: 8.w),
                      Text(
                        "Your Recovery Status",
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  _isLoading
                      ? Shimmer.fromColors(
                          baseColor:
                              Theme.of(context).brightness == Brightness.dark
                              ? Colors.white.withOpacity(0.3)
                              : Colors.grey[300]!,
                          highlightColor:
                              Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.grey[100]!,
                          child: Container(
                            width: 150.w,
                            height: 20.h,
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                        )
                      : Text(
                          "Day $_postpartumDays Postpartum",
                          style: TextStyle(
                            fontSize: 20.sp,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                  SizedBox(height: 16.h),
                  _isLoading
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: LinearProgressIndicator(
                            backgroundColor: Colors.white.withOpacity(0.2),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pinkAccent,
                            ),
                            minHeight: 10.h,
                          ),
                        )
                      : AnimatedBuilder(
                          animation: _animationController,
                          builder: (context, child) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(8.r),
                              child: LinearProgressIndicator(
                                value:
                                    _recoveryProgress *
                                    _animationController.value,
                                backgroundColor: Colors.white.withOpacity(0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  pinkAccent,
                                ),
                                minHeight: 10.h,
                              ),
                            );
                          },
                        ),
                  SizedBox(height: 10.h),
                  _isLoading
                      ? Shimmer.fromColors(
                          baseColor:
                              Theme.of(context).brightness == Brightness.dark
                              ? Colors.white.withOpacity(0.3)
                              : Colors.grey[300]!,
                          highlightColor:
                              Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.grey[100]!,
                          child: Container(
                            width: 120.w,
                            height: 14.h,
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                        )
                      : Text(
                          "${(_recoveryProgress * 100).round()}% complete",
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                ],
              ),
            ),
            SizedBox(width: 16.w),
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0.25),
                      Colors.white.withOpacity(0.15),
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(Icons.favorite, color: pinkAccent, size: 36.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hydrationTracker() {
    return PBMCTheme.fadeIn(
      duration: const Duration(milliseconds: 600),
      child: PBMCTheme.glassCard(
        context: context,
        padding: EdgeInsets.all(20.w),
        margin: EdgeInsets.zero,
        blur: 15,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.water_drop,
                  color: const Color(0xFF64B5F6),
                  size: 20.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  "Hydration Tracker",
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: _getTextColor(),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _decrementWater,
                    borderRadius: BorderRadius.circular(30.r),
                    child: Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.remove,
                        color: secondaryColor,
                        size: 24.sp,
                      ),
                    ),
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
                        builder: (context, child) => CircularProgressIndicator(
                          value:
                              (_waterIntake / _waterGoal) *
                              _animationController.value,
                          backgroundColor: const Color(
                            0xFF64B5F6,
                          ).withOpacity(0.2),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF64B5F6),
                          ),
                          strokeWidth: 14,
                          strokeCap: StrokeCap.round,
                        ),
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
                              color: _getTextColor(),
                            ),
                          ),
                        ),
                        Text(
                          "glasses",
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: _getTextColor(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _incrementWater,
                    borderRadius: BorderRadius.circular(30.r),
                    child: Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add,
                        color: secondaryColor,
                        size: 24.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF64B5F6).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  "Goal: $_waterGoal glasses",
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: const Color(0xFF64B5F6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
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
        _actionCard(
          Icons.favorite,
          "Recovery Plan",
          const Color.fromARGB(255, 244, 243, 244),
          () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => NutritionistListScreen(),
                transitionsBuilder: (_, a, __, c) =>
                    FadeTransition(opacity: a, child: c),
              ),
            );
          },
        ),
        _actionCard(
          Icons.medical_services,
          "Health Check-in",
          const Color.fromARGB(255, 255, 255, 255),
          () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => DailyHealthDashboard(),
                transitionsBuilder: (_, a, __, c) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(a),
                    child: c,
                  );
                },
              ),
            );
          },
        ),
        _actionCard(
          Icons.people,
          "Caretaker",
          const Color.fromARGB(255, 255, 255, 255),
          () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => CaretakerMainScreen(),
                transitionsBuilder: (_, animation, __, child) {
                  return ScaleTransition(scale: animation, child: child);
                },
              ),
            );
          },
        ),
        // _actionCard(
        //   Icons.history,
        //   "Caretaker History",
        //   const Color.fromARGB(255, 255, 255, 255),
        //   () {
        //     Navigator.push(
        //       context,
        //       PageRouteBuilder(
        //         pageBuilder: (_, __, ___) => const MotherHistoryScreen(),
        //         transitionsBuilder: (_, animation, __, child) {
        //           return FadeTransition(opacity: animation, child: child);
        //         },
        //       ),
        //     );
        //   },
        // ),
        _actionCard(
          Icons.note_add,
          "Blogs",
          const Color.fromARGB(255, 251, 251, 251),
          () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => BlogDiscoverScreen(),
                transitionsBuilder: (_, a, __, c) {
                  return RotationTransition(
                    turns: Tween<double>(begin: 0.5, end: 1).animate(a),
                    child: c,
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _actionCard(
    IconData icon,
    String title,
    Color color,
    VoidCallback onTap,
  ) {
    return PBMCTheme.fadeIn(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: PBMCTheme.mediumRadius,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: Theme.of(context).brightness == Brightness.dark
                    ? [
                        PBMCTheme.motherSecondary,
                        PBMCTheme.motherSecondary.withOpacity(0.8),
                      ]
                    : [
                        PBMCTheme.motherCardLight,
                        PBMCTheme.motherCardLight.withOpacity(0.9),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: PBMCTheme.mediumRadius,
              border: Border.all(color: color.withOpacity(0.3), width: 1),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.2),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withOpacity(0.25),
                        color.withOpacity(0.15),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: color, size: 30.sp),
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: _getTextColor(),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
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
                      baseColor: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withOpacity(0.3)
                          : Colors.grey[300]!,
                      highlightColor:
                          Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.grey[100]!,
                      child: Container(
                        width: 60.w,
                        height: 16.h,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color.fromARGB(255, 0, 0, 0)
                            : Colors.black87,
                      ),
                    )
                  : TextButton(
                      onPressed: () {},
                      child: Text(
                        "View All",
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color.fromARGB(
                                  255,
                                  0,
                                  0,
                                  0,
                                ).withOpacity(0.8)
                              : PBMCTheme.primaryColor,
                        ),
                      ),
                    ),
            ),
          ],
        ),
        SizedBox(height: 12.h),

        if (_upcomingAppts$ == null)
          _appointmentSkeletonList()
        else
          StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
            stream: _upcomingAppts$,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return _appointmentSkeletonList();
              }

              final docs = snap.data ?? const [];
              if (docs.isEmpty) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  child: Text(
                    "No upcoming appointments.",
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color.fromARGB(255, 6, 6, 6).withOpacity(0.8)
                          : const Color.fromARGB(255, 254, 254, 254),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (int i = 0; i < docs.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == docs.length - 1 ? 0 : 12.h,
                      ),
                      child: _buildAppointmentCard(docs[i], isFirst: i == 0),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _appointmentSkeletonList() {
    return Column(
      children: List.generate(
        2,
        (_) => Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: Shimmer.fromColors(
            baseColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withOpacity(0.2)
                : Colors.grey[300]!,
            highlightColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withOpacity(0.4)
                : Colors.grey[100]!,
            child: Container(
              height: 78.h,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc, {
    bool isFirst = false,
  }) {
    final m = doc.data();
    final doctorName = (m['doctorName'] ?? 'Doctor').toString();
    final specialization = (m['doctorSpecialization'] ?? m['category'] ?? '')
        .toString();
    final status = (m['status'] ?? '').toString();
    final doctorId = (m['doctorId'] ?? '').toString();

    DateTime? when;
    final ts = m['scheduledAt'];
    if (ts is Timestamp) when = ts.toDate();
    if (ts is DateTime) when = ts;

    final timeText = when == null
        ? '—'
        : "${_weekday(when.weekday)}, ${_two(when.hour)}:${_two(when.minute)}";

    return SlideTransition(
      position:
          Tween<Offset>(
            begin: Offset(isFirst ? -1 : 1, 0),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: _animationController,
              curve: Interval(
                isFirst ? 0.6 : 0.7,
                1,
                curve: Curves.easeOutBack,
              ),
            ),
          ),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: _getCardColor(),
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6.r,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: pinkAccent.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.medical_services,
                color: primaryColor,
                size: 24.sp,
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: _getTextColor(),
                    ),
                  ),
                  if (specialization.isNotEmpty)
                    Text(
                      specialization,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.7)
                            : Colors.grey[600],
                      ),
                    ),
                  // Doctor Rating
                  if (doctorId.isNotEmpty)
                    FutureBuilder<double>(
                      future: _getDoctorRating(doctorId),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Padding(
                            padding: EdgeInsets.only(top: 4.h),
                            child: SizedBox(
                              height: 14.h,
                              child: Shimmer.fromColors(
                                baseColor: Colors.grey[300]!,
                                highlightColor: Colors.grey[100]!,
                                child: Container(
                                  width: 80.w,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        }

                        final rating = snapshot.data ?? 0.0;
                        if (rating == 0.0) return const SizedBox.shrink();

                        return Padding(
                          padding: EdgeInsets.only(top: 4.h),
                          child: Row(
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 14.sp,
                                color: Colors.amber[700],
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                '${rating.toStringAsFixed(1)} rating',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white70
                                      : Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    timeText,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _weekday(int w) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(w - 1).clamp(0, 6)];
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<double> _getDoctorRating(String doctorId) async {
    try {
      final ratings = await FirebaseFirestore.instance
          .collection('ratings')
          .where('doctorId', isEqualTo: doctorId)
          .get();

      if (ratings.docs.isEmpty) return 0.0;

      double totalRating = 0;
      int count = 0;
      for (final doc in ratings.docs) {
        final rating = doc['rating'];
        if (rating is num) {
          totalRating += rating.toDouble();
          count++;
        }
      }

      return count == 0 ? 0.0 : totalRating / count;
    } catch (e) {
      debugPrint('Error fetching doctor rating: $e');
      return 0.0;
    }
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
  ImplicitlyAnimatedWidgetState<AnimatedCountup> createState() =>
      _AnimatedCountupState();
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
    _value =
        visitor(
              _value,
              widget.end,
              (dynamic value) => Tween<double>(begin: value as double),
            )
            as Tween<double>;
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value!.evaluate(animation));
  }
}
