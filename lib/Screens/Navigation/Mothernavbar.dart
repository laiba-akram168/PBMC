import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/service/chat_api.dart';
import '../Mother side/Marketplace/Marketplace.dart';
import '../Mother side/Mother/Mother_Dashboard.dart';
import '../Mother side/Mother/chatbot_screen.dart';
import '../Mother side/Mother/profile_screen.dart';
import '../../../constants/pbmc_theme.dart';
import '../Mother side/Therapy/Dashboard.dart';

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
    // Setup ChatApi with baseUrl and user ID
    final chatApi = ChatApi(
      // For web testing:
      // baseUrl: 'http://127.0.0.1:8000',

      // For Android emulator (10.0.2.2 routes to host's 127.0.0.1):
      baseUrl: 'http://10.0.2.2:8000',

      // Production:
      // baseUrl: 'https://pbmc-chatbot-api.onrender.com',

      userId: widget.userId,
      weeksPostpartum: null, // Set this if you have the data available
    );

    _screens = <Widget>[
      Dashboard(),
      MotherTherapyHomeScreen(),
      PostpartumMarketplace(),
      ChatbotScreen(api: chatApi),
      MotherProfileScreen(
        userId: widget.userId,
        email: widget.email,
      ),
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
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PBMCTheme.cardColor,
              PBMCTheme.primaryColor,
            ],
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 16.w,
              color: Colors.black.withOpacity(0.2),
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24.r),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20.w,
              vertical: 8.h,
            ),
            child: GNav(
              rippleColor: Colors.white.withOpacity(0.2),
              hoverColor: Colors.white.withOpacity(0.1),
              gap: 5.w,
              activeColor: Colors.white,
              iconSize: 24.w,
              padding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 12.h,
              ),
              duration: const Duration(milliseconds: 400),
              tabBackgroundColor: Colors.white.withOpacity(0.2),
              color: Colors.white.withOpacity(0.7),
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
                  iconActiveColor: Colors.white,
                  text: 'Home',
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Colors.white,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 0
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.4),
                                Colors.white.withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.health,
                  iconSize: 24.w,
                  iconActiveColor: Colors.white,
                  text: 'Therapy',
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Colors.white,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 1
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.4),
                                Colors.white.withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.shop,
                  iconSize: 24.w,
                  iconActiveColor: Colors.white,
                  text: 'Market',
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Colors.white,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 2
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.4),
                                Colors.white.withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.message,
                  iconSize: 24.w,
                  iconActiveColor: Colors.white,
                  text: 'ChatBot',
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Colors.white,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 3
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.4),
                                Colors.white.withOpacity(0.1),
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
                GButton(
                  icon: Iconsax.profile_circle,
                  iconSize: 24.w,
                  iconActiveColor: Colors.white,
                  text: 'Profile',
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  textColor: Colors.white,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  leading: _selectedIndex == 4
                      ? Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.4),
                                Colors.white.withOpacity(0.1),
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
