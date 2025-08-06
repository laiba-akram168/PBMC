
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'AppointmentScreen.dart';
import 'booking_screen.dart';

class VirtualTherapyScreen extends StatefulWidget {
  final String motherId;
  final Map<String, dynamic> bookingData;

  const VirtualTherapyScreen({super.key, required this.motherId, required this.bookingData});

  @override
  _VirtualTherapyScreenState createState() => _VirtualTherapyScreenState();
}

class _VirtualTherapyScreenState extends State<VirtualTherapyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: Text(
          'Virtual Therapy',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: PBMCTheme.cardColor,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: PBMCTheme.primaryColor,
          labelColor: PBMCTheme.primaryColor,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          tabs: const [
            Tab(icon: Icon(Icons.search), text: 'Find Doctor'),
            Tab(icon: Icon(Icons.calendar_today), text: 'My Appointments'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          DoctorBookingScreen(motherId: widget.motherId, bookingData:widget.bookingData),
          AppointmentScreen(motherId: widget.motherId)
        ],
      ),
    );
  }
}
