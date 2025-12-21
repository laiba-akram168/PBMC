import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/Screens/marketplace/marketplace_screen.dart';
import '../Mother side/Mother/Mother_Dashboard.dart';
import '../Mother side/Mother/chatbot_screen.dart';
import '../Mother side/Mother/profile_screen.dart';
import '../../../constants/pbmc_theme.dart';
import '../Mother side/Therapy/Dashboard.dart';
import '../Mother side/Health_checkin/Dashboard.dart';

class MotherDashboard extends StatefulWidget {
  final String userId;
  final String email;
  final Map<String, dynamic> bookingData;

  const MotherDashboard({
    Key? key,
    required this.userId,
    required this.email,
    required this.bookingData,
  }) : super(key: key);

  @override
  State<MotherDashboard> createState() => _MotherDashboardState();
}

class _MotherDashboardState extends State<MotherDashboard> {
  int _selectedIndex = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = <Widget>[
      Dashboard(),
      MotherTherapyHomeScreen(),
      MarketplaceScreen(),
      PpdChatScreen(),
      MotherProfileScreen(userId: widget.userId, email: widget.email),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _screens[_selectedIndex],
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: PBMCTheme.motherSideGradient,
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
              rippleColor: Color(0xFF7CB8A5).withOpacity(0.2),
              hoverColor: Color(0xFF7CB8A5).withOpacity(0.1),
              gap: 5.w,
              activeColor: Color(0xFF7CB8A5),
              iconSize: 24.w,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              duration: const Duration(milliseconds: 400),
              tabBackgroundColor: Color(0xFF7CB8A5).withOpacity(0.2),
              color: Color(0xFF5A9B88).withOpacity(0.7),
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              curve: Curves.easeOutExpo,
              tabs: [
                GButton(
                  icon: Iconsax.home_2,
                  iconSize: 24.w,
                  iconActiveColor: Color(0xFF7CB8A5),
                  text: 'Home',
                  textStyle: TextStyle(
                    color: Color(0xFF5A9B88),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Color(0xFF5A9B88),
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 0
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF7CB8A5).withOpacity(0.4),
                                Color(0xFF7CB8A5).withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.health,
                  iconSize: 24.w,
                  iconActiveColor: Color(0xFF7CB8A5),
                  text: 'Therapy',
                  textStyle: TextStyle(
                    color: Color(0xFF5A9B88),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Color(0xFF5A9B88),
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 1
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF7CB8A5).withOpacity(0.4),
                                Color(0xFF7CB8A5).withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.shop,
                  iconSize: 24.w,
                  iconActiveColor: Color(0xFF7CB8A5),
                  text: 'Market',
                  textStyle: TextStyle(
                    color: Color(0xFF5A9B88),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Color(0xFF5A9B88),
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 2
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF7CB8A5).withOpacity(0.4),
                                Color(0xFF7CB8A5).withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.message,
                  iconSize: 24.w,
                  iconActiveColor: Color(0xFF7CB8A5),
                  text: 'ChatBot',
                  textStyle: TextStyle(
                    color: Color(0xFF5A9B88),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Color(0xFF5A9B88),
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 3
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF7CB8A5).withOpacity(0.4),
                                Color(0xFF7CB8A5).withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.profile_circle,
                  iconSize: 24.w,
                  iconActiveColor: Color(0xFF7CB8A5),
                  text: 'Profile',
                  textStyle: TextStyle(
                    color: Color(0xFF5A9B88),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Color(0xFF5A9B88),
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 4
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF7CB8A5).withOpacity(0.4),
                                Color(0xFF7CB8A5).withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
