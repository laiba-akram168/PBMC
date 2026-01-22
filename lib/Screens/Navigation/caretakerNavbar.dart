import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../careTakerSide/MainScreens/caretakerDashboard.dart';
import '../careTakerSide/MainScreens/caretakerRequest.dart';
import '../careTakerSide/Authentications/caretakerProfile.dart';
import '../../../constants/pbmc_theme.dart';

class CaretakerNavBar extends StatefulWidget {
  @override
  State<CaretakerNavBar> createState() => _CaretakerNavBarState();
}

class _CaretakerNavBarState extends State<CaretakerNavBar> {
  int _selectedIndex = 0;

  List<Widget> get _screens {
    final user = FirebaseAuth.instance.currentUser;
    return [
      CaretakerDashboard(),
      CaretakerRequestsScreen(),
      CaretakerProfileScreen(userId: user?.uid ?? '', email: user?.email ?? ''),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _screens[_selectedIndex],
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: PBMCTheme.motherSideGradient, // SAME AS MOTHER
          boxShadow: [
            BoxShadow(
              blurRadius: 16.w,
              color: Colors.black.withOpacity(0.2),
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
            child: GNav(
              rippleColor: const Color(0xFF7CB8A5).withOpacity(0.2),
              hoverColor: const Color(0xFF7CB8A5).withOpacity(0.1),
              gap: 6.w,
              iconSize: 24.w,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutExpo,

              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() => _selectedIndex = index);
              },

              // COLORS (same as Mother)
              color: const Color(0xFF5A9B88).withOpacity(0.7),
              activeColor: const Color(0xFF7CB8A5),
              tabBackgroundColor: const Color(0xFF7CB8A5).withOpacity(0.2),

              tabs: const [
                GButton(icon: Icons.home_filled, text: 'Home'),
                GButton(icon: Icons.book_online, text: 'Requests'),
                GButton(icon: Icons.person, text: 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
