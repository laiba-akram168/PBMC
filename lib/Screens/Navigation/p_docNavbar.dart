import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../doctorSide/Psychiatrist/AppointmentScheduleScreen.dart';
import '../doctorSide/Psychiatrist/Dashboard.dart';
import '../doctorSide/Psychiatrist/Profile.dart';
import '../doctorSide/Psychiatrist/SessionHistoryScreen.dart';


class pDoctorNavBar extends StatefulWidget {
  @override
  _pDoctorNavBarState createState() => _pDoctorNavBarState();
}

class _pDoctorNavBarState extends State<pDoctorNavBar> {
  int _selectedIndex = 0;
  String _doctorId = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorId();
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final List<Widget> _screens = [
      PsychiatristDashboardScreen(),
      AppointmentScheduleScreen(),
      SessionHistoryScreen(),
      PsychiatristProfileScreen(),
    ];

    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                blurRadius: 20,
                color: Colors.grey.withOpacity(0.1),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.03,
              vertical: 10,
            ),
            child: GNav(
              gap: 6,
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth < 350 ? 8 : 16,
                vertical: screenWidth < 350 ? 8 : 12,
              ),
              backgroundColor: Colors.white,
              color: const Color(0xFF6F5792),
              activeColor: Colors.white,
              tabBackgroundColor: const Color(0xFF6F5792),
              iconSize: screenWidth < 350 ? 20 : 22,
              textStyle: TextStyle(
                fontSize: screenWidth < 350 ? 12 : 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              tabs: const [
                GButton(icon: Icons.home_filled, text: 'Home'),
                GButton(icon: Icons.book_online, text: 'Appointment'),
                GButton(icon: Icons.history, text: 'History'),
                GButton(icon: Icons.person_2, text: 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
