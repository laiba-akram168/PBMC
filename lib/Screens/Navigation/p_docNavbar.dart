import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../doctorSide/Psychiatrist/AppointmentScheduleScreen.dart';
import '../doctorSide/Psychiatrist/Dashboard.dart';
import '../doctorSide/Psychiatrist/Profile.dart';
import '../doctorSide/Psychiatrist/SessionHistoryScreen.dart';
import '../../../constants/pbmc_theme.dart';

class pDoctorNavBar extends StatefulWidget {
  @override
  _pDoctorNavBarState createState() => _pDoctorNavBarState();
}

class _pDoctorNavBarState extends State<pDoctorNavBar>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  String _doctorId = '';
  bool _isLoading = true;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _loadDoctorId();
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctorId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _doctorId = prefs.getString('doctorId') ?? '';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: PBMCTheme.cardColor,
        body: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      );
    }

    final List<Widget> _screens = [
      DoctorDashboardScreen(),
      AppointmentScheduleScreen(),
      SessionHistoryScreen(),
      PsychiatristProfileScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _screens[_selectedIndex],
          transitionBuilder: (child, animation) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: _selectedIndex > _previousIndex
                    ? const Offset(1, 0)
                    : const Offset(-1, 0),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: _buildAnimatedNavBar(),
    );
  }

  Widget _buildAnimatedNavBar() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PBMCTheme.cardColor.withOpacity(0.9),
            PBMCTheme.primaryColor.withOpacity(0.9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 16,
            color: Colors.black.withOpacity(0.2),
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 8,
          ),
          child: GNav(
            rippleColor: Colors.white.withOpacity(0.2),
            hoverColor: Colors.white.withOpacity(0.1),
            gap: 8,
            activeColor: Colors.white,
            iconSize: 24,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            duration: const Duration(milliseconds: 400),
            tabBackgroundColor: Colors.white.withOpacity(0.2),
            color: Colors.white.withOpacity(0.7),
            selectedIndex: _selectedIndex,
            onTabChange: (index) {
              setState(() {
                _previousIndex = _selectedIndex;
                _selectedIndex = index;
                _animationController.reset();
                _animationController.forward();
              });
            },
            curve: Curves.easeOutExpo,
            tabs: [
              _buildNavButton(
                index: 0,
                icon: Icons.home_filled,
                label: 'Home',
              ),
              _buildNavButton(
                index: 1,
                icon: Icons.book_online,
                label: 'Appointments',
              ),
              _buildNavButton(
                index: 2,
                icon: Icons.history,
                label: 'History',
              ),
              _buildNavButton(
                index: 3,
                icon: Icons.person,
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  GButton _buildNavButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    return GButton(
      icon: icon,
      iconSize: 24,
      iconActiveColor: Colors.white,
      text: label,
      textStyle: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      textColor: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      leading: _selectedIndex == index
          ? ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.elasticOut,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.4),
                Colors.white.withOpacity(0.1),
              ],
            ),
          ),
        ),
      )
          : null,
    );
  }
}