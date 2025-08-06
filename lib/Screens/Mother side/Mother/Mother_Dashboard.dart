import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/animation.dart';
import '../../../constants/pbmc_theme.dart';
import '../Blogs/Blogs/blog_home_screen.dart';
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
  late Animation<double> _animation;
  bool _isDarkMode = false;
  int _waterIntake = 5;
  final int _waterGoal = 8;

  final Color primaryColor = PBMCTheme.primaryColor;
  final Color secondaryColor = PBMCTheme.secondaryColor;
  final Color accentColor = PBMCTheme.accentColor;
  final Color pinkAccent = const Color(0xFFC29BD3);

  final Color darkPrimary = const Color(0xFF2A1E33);
  final Color darkSecondary = const Color(0xFF4A3B5A);
  final Color darkAccent = const Color(0xFF362847);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }


  void _toggleDarkMode() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  void _incrementWater() {
    if (_waterIntake < _waterGoal) {
      setState(() {
        _waterIntake++;
      });
    }
  }

  void _decrementWater() {
    if (_waterIntake > 0) {
      setState(() {
        _waterIntake--;
      });
    }
  }

  Color _getBackgroundColor() {
    return _isDarkMode ? darkPrimary : PBMCTheme.cardColor;
  }

  Color _getCardColor() {
    return _isDarkMode ? darkSecondary : Colors.white;
  }

  Color _getTextColor() {
    return _isDarkMode ? Colors.white : Colors.black;
  }

  TextStyle _titleStyle() {
    return TextStyle(
      fontSize: 22.sp,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _getBackgroundColor(),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Welcome back,", style: TextStyle(
              fontSize: 16.sp,
              color: Colors.white.withOpacity(0.8),
            )),
            Text("Laiba 👩‍🍼", style: TextStyle(
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            )),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: _toggleDarkMode,
            color: Colors.white,
          ),
          IconButton(
            icon: const Icon(Icons.smart_toy),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatbotScreen()),
              );
            },
            tooltip: 'Chat Support',
            color: Colors.white,
          ),
        ],
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _animation,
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
                        _weeklyProgressChart(),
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
    return Container(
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
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Your Recovery Status", style: TextStyle(
                  fontSize: 16.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                )),
                SizedBox(height: 8.h),
                Text("Day 12 Postpartum", style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.white.withOpacity(0.9),
                )),
                SizedBox(height: 16.h),
                LinearProgressIndicator(
                  value: 0.65,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(pinkAccent),
                  minHeight: 8.h,
                  borderRadius: BorderRadius.circular(4.r),
                ),
                SizedBox(height: 8.h),
                Text("65% recovery progress", style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.white.withOpacity(0.8),
                )),
              ],
            ),
          ),
          SizedBox(width: 16.w),
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.favorite, color: Colors.white, size: 32.sp),
          ),
        ],
      ),
    );
  }

  Widget _weeklyProgressChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Weekly Progress", style: _titleStyle()),
        SizedBox(height: 12.h),
        Container(
          height: 180.h,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: _getCardColor(),
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8.r,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: 100,
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      const days = [
                        'Mon',
                        'Tue',
                        'Wed',
                        'Thu',
                        'Fri',
                        'Sat',
                        'Sun'
                      ];
                      return Padding(
                        padding: EdgeInsets.only(top: 8.h),
                        child: Text(days[value.toInt()],
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: _getTextColor(),
                            )),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              gridData: FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barGroups: [
                BarChartGroupData(
                  x: 0,
                  barRods: [
                    BarChartRodData(
                      toY: 20,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 1,
                  barRods: [
                    BarChartRodData(
                      toY: 35,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 2,
                  barRods: [
                    BarChartRodData(
                      toY: 50,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 3,
                  barRods: [
                    BarChartRodData(
                      toY: 65,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 4,
                  barRods: [
                    BarChartRodData(
                      toY: 45,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 5,
                  barRods: [
                    BarChartRodData(
                      toY: 70,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 6,
                  barRods: [
                    BarChartRodData(
                      toY: 65,
                      color: pinkAccent,
                      width: 16.w,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hydrationTracker() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: _getCardColor(),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8.r,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Hydration Tracker", style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: _getTextColor(),
          )),
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _decrementWater,
                icon: Icon(Icons.remove_circle_outline,
                    color: secondaryColor, size: 32.sp),
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150.w,
                    height: 150.w,
                    child: CircularProgressIndicator(
                      value: _waterIntake / _waterGoal,
                      strokeWidth: 12,
                      backgroundColor: _isDarkMode
                          ? darkAccent
                          : accentColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          const Color(0xFF64B5F6)),
                    ),
                  ),
                  Column(
                    children: [
                      Text("$_waterIntake", style: TextStyle(
                        fontSize: 36.sp,
                        fontWeight: FontWeight.bold,
                        color: _getTextColor(),
                      )),
                      Text("glasses", style: TextStyle(
                        fontSize: 14.sp,
                        color: _getTextColor(),
                      )),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: _incrementWater,
                icon: Icon(Icons.add_circle_outline,
                    color: secondaryColor, size: 32.sp),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Center(
            child: Text("Goal: $_waterGoal glasses", style: TextStyle(
              fontSize: 14.sp,
              color: _getTextColor().withOpacity(0.7),
            )),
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
          Navigator.push(context, MaterialPageRoute(builder: (_) =>  NutritionistListScreen()));
        }),
        _actionCard(Icons.medical_services, "Health Check-in", const Color(
            0xFF425E9A), () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => DailyHealthDashboard()));
        }),
        _actionCard(Icons.people, "Caretaker", const Color(0xFF4BA869), () {

          Navigator.push(context, MaterialPageRoute(builder: (_) => const FindCaretakerScreen()));
        }),
        _actionCard(Icons.note_add, "Blogs", const Color(0xFFB39564), () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => PostpartumBlogHomeScreen()));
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
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color.withOpacity(0.8), size: 28.sp),
            ),
            SizedBox(height: 12.h),
            Text(title, style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: _getTextColor(),
            )),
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
           ]
        ),
        SizedBox(height: 12.h),
        _appointmentCard(
            "Dr. Emily Carter", "Obstetrician", "Mon, 10:00 AM", Icons.female),
        SizedBox(height: 12.h),
        _appointmentCard("Dr. Sarah Johnson", "Pediatrician", "Wed, 2:00 PM",
            Icons.medical_services),
      ],
    );
  }

  Widget _appointmentCard(String name, String specialty, String time,
      IconData icon) {
    return Container(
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
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: pinkAccent.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: primaryColor, size: 24.sp),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: _getTextColor(),
                )),
                Text(specialty, style: TextStyle(
                  fontSize: 12.sp,
                  color: _isDarkMode
                      ? Colors.white.withOpacity(0.7)
                      : Colors.grey[600],
                )),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(time, style: TextStyle(
              fontSize: 12.sp,
              color: primaryColor,
              fontWeight: FontWeight.bold,
            )),
          ),
        ],
      ),
    );
  }

}