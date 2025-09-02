// import 'package:flutter/material.dart';
// import 'package:google_nav_bar/google_nav_bar.dart';
// import '../careTakerSide/MainScreens/caretakerAvailability.dart';
// import '../careTakerSide/MainScreens/caretakerDashboard.dart';
// import '../careTakerSide/MainScreens/caretakerJobLocation.dart';
// import '../careTakerSide/MainScreens/caretakerRequest.dart';
//
//
// class CaretakerNavBar extends StatefulWidget {
//   @override
//   _CaretakerNavBarState createState() => _CaretakerNavBarState();
// }
//
// class _CaretakerNavBarState extends State<CaretakerNavBar> {
//   int _selectedIndex = 0;
//
//   final List<Widget> _screens = [
//     CaretakerDashboard(),
//     CaretakerRequestsScreen(),
//     JobLocationScreen(),
//     ProfileAvailabilityScreen(),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     double screenWidth = MediaQuery.of(context).size.width;
//
//     return Scaffold(
//       body: _screens[_selectedIndex],
//       bottomNavigationBar: SafeArea(
//         child: Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             boxShadow: [
//               BoxShadow(
//                 blurRadius: 20,
//                 color: const Color.fromARGB(255, 245, 242, 242).withOpacity(0.1),
//               )
//             ],
//           ),
//           child: Padding(
//             padding: EdgeInsets.symmetric(
//               horizontal: screenWidth * 0.03, // responsive horizontal padding
//               vertical: 10,
//             ),
//             child: GNav(
//               gap: 6,
//               padding: EdgeInsets.symmetric(
//                 horizontal: screenWidth * 0.03,
//                 vertical: screenWidth < 350 ? 8 : 12, // smaller on small phones
//               ),
//               selectedIndex: _selectedIndex,
//               onTabChange: (index) {
//                 setState(() {
//                   _selectedIndex = index;
//                 });
//               },
//               backgroundColor: Colors.white,
//               color: Color(0xFF6F5792),
//               activeColor: Colors.white,
//               tabBackgroundColor: Color(0xFF6F5792),
//               iconSize: screenWidth < 350 ? 20 : 22,
//               textStyle: TextStyle(
//                 fontSize: screenWidth < 350 ? 12 : 14,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.white
//               ),
//               tabs: [
//                 GButton(icon: Icons.home_filled, text: 'Home'),
//                 GButton(icon: Icons.book_online, text: 'Appointment'),
//                 GButton(icon: Icons.history, text: 'History'),
//                 GButton(icon: Icons.event_available, text: 'Availability'),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
