import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import '../doctorSide/Nutrition/Dashboard.dart';
import '../doctorSide/Nutrition/Notification.dart';
import '../doctorSide/Nutrition/Profile.dart';
import '../doctorSide/Nutrition/RecoveryPlanReaquest.dart';

class DoctorNavBar extends StatefulWidget {
  const DoctorNavBar({super.key});

  @override
  _DoctorNavBarState createState() => _DoctorNavBarState();
}

class _DoctorNavBarState extends State<DoctorNavBar> {
  int _selectedIndex = 0;
  String _doctorId = '';
  String _doctorName = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorData();
  }

  Future<void> _loadDoctorData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _doctorId = prefs.getString('doctorId') ?? '';
      _doctorName = prefs.getString('doctorName') ?? '';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: PBMCTheme.primaryColor,
        body: Center(
          child: CircularProgressIndicator(
            color: PBMCTheme.accentColor,
          ),
        ),
      );
    }

    final List<Widget> _screens = [
      NutritionistDashboardScreen(),
      RecoveryPlanRequestsScreen( nutritionistId: _doctorId, nutritionistName: _doctorName,),
      NutritionistNotificationScreen(doctorId: _doctorId),
      NutritionistProfileScreen(),
    ];

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 350;

    return Scaffold(
      backgroundColor: PBMCTheme.primaryColor,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PBMCTheme.primaryColor,
              PBMCTheme.primaryColor.withOpacity(0.9),
            ],
          ),
        ),
        child: _screens[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          boxShadow: [
            BoxShadow(
              blurRadius: 20,
              color: Colors.black.withOpacity(0.1),
            ),
          ],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 12 : 20,
              vertical: 8,
            ),
            child: GNav(
              gap: isSmallScreen ? 4 : 8,
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 10 : 16,
                vertical: isSmallScreen ? 10 : 12,
              ),
              backgroundColor: PBMCTheme.cardColor,
              color: PBMCTheme.textSecondary,
              activeColor: PBMCTheme.accentColor,
              tabBackgroundColor: PBMCTheme.primaryColor.withOpacity(0.2),
              iconSize: isSmallScreen ? 20 : 24,
              textStyle: TextStyle(
                fontSize: isSmallScreen ? 12 : 14,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.accentColor,
              ),
              tabMargin: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 4 : 6,
              ),
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 300),
              tabs: [
                GButton(
                  icon: Icons.dashboard_rounded,
                  text: 'Dashboard',
                  iconActiveColor: PBMCTheme.accentColor,
                ),
                GButton(
                  icon: Icons.list_alt_rounded,
                  text: 'Requests',
                  iconActiveColor: PBMCTheme.accentColor,
                ),
                GButton(
                  icon: Icons.notifications_active_rounded,
                  text: 'Alerts',
                  iconActiveColor: PBMCTheme.accentColor,
                ),
                GButton(
                  icon: Icons.person_rounded,
                  text: 'Profile',
                  iconActiveColor: PBMCTheme.accentColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}