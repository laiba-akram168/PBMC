import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/therapist_profile%20screen.dart';
import 'methodScreen.dart';
import 'dart:io';

class DoctorBookingScreen extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  final String motherId;
  const DoctorBookingScreen({super.key, required this.motherId, required this.bookingData});

  @override
  _DoctorBookingScreenState createState() => _DoctorBookingScreenState();
}

class _DoctorBookingScreenState extends State<DoctorBookingScreen> {
  List<Map<String, dynamic>> doctors = [];
  bool isLoading = true;


  final List<String> acceptedPsychiatrists = [
    "Postpartum Psychiatrist",
    "General Psychiatrist",
    "Child Psychiatrist",
    "Anxiety Specialist",
    "Depression Specialist",
    "OCD Specialist"
  ];
  String get apiBaseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    return 'http://192.168.1.6:5000';
  }

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    final url = Uri.parse('$apiBaseUrl/api/doctor/psychiatrists');
    try {
      final response = await http.get(url);
      print("📡 API Response: ${response.body}");
      if (response.statusCode == 200) {
        final List decoded = json.decode(response.body);

        final filteredDoctors = decoded.where((doc) {
          final category = doc['category']?.toString().trim();
          final availability = doc['availability'];
          final hasValidAvailability = availability is List && availability.isNotEmpty;
          final isAccepted = acceptedPsychiatrists.contains(category);
          print("🔍 ${doc['name']} | $category | Accepted: $isAccepted | Availability: $hasValidAvailability");
          return isAccepted && hasValidAvailability;
        }).map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e)).toList();

        setState(() {
          doctors = filteredDoctors;
          isLoading = false;
        });
      } else {
        print("❌ Error: Status code ${response.statusCode}");
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("❌ Exception during doctor fetch: $e");
      setState(() => isLoading = false);
    }
  }

  void _openDoctorProfile(Map<String, dynamic> doctor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DoctorProfileScreen(doctor: doctor),
      ),
    );
  }

  void _bookAppointment(Map<String, dynamic> doctor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MethodScreen(
          doctorId: doctor['_id'],
          motherId: widget.motherId,
          doctor: doctor,
          bookingData: widget.bookingData,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: PBMCTheme.primaryColor))
          : doctors.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medical_services_outlined, size: 64.w, color: Colors.white54),
            SizedBox(height: 16.h),
            Text('No Doctors Available',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.w600)),
            SizedBox(height: 8.h),
            Text('Please check back later',
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp)),
          ],
        ),
      )
          : ListView.builder(
        padding: EdgeInsets.all(16.w),
        itemCount: doctors.length,
        itemBuilder: (context, index) {
          final doctor = doctors[index];
          return _buildDoctorCard(doctor);
        },
      ),
    );
  }

  Widget _buildDoctorCard(Map<String, dynamic> doctor) {
    return Card(
      margin: EdgeInsets.only(bottom: 16.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      elevation: 2,
      color: Colors.white.withOpacity(0.05),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => _openDoctorProfile(doctor),
                  borderRadius: BorderRadius.circular(40.r),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.5), width: 2),
                    ),
                    child: ClipOval(
                      child: Image.network(
                        doctor['profileImageUrl'] ?? '',
                        width: 80.w,
                        height: 80.w,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(Icons.person, size: 80.w, color: Colors.white70),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor['name'] ?? 'Dr. Unknown',
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.w600)),
                      SizedBox(height: 4.h),
                      Text(doctor['category'] ?? 'Psychiatrist',
                          style: GoogleFonts.poppins(color: PBMCTheme.primaryColor, fontSize: 14.sp)),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 16.w),
                          SizedBox(width: 4.w),
                          Text((doctor['rating'] ?? '4.5').toString(),
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.sp)),
                          SizedBox(width: 16.w),
                          Icon(Icons.work_outline, color: Colors.white70, size: 16.w),
                          SizedBox(width: 4.w),
                          Text('${doctor['experience'] ?? '5'} yrs exp',
                              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.w,
              children: (doctor['services'] is List
                  ? List<String>.from(doctor['services'])
                  : ['Postpartum', 'Anxiety', 'Depression'])
                  .map((specialization) => Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: PBMCTheme.primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(specialization,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.sp)),
              ))
                  .toList(),
            ),
            SizedBox(height: 16.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Consultation Fee',
                        style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12.sp)),
                    Text('PKR ${doctor['fee'] ?? '2000'}',
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.w600)),
                  ],
                ),
                ElevatedButton(
                  onPressed: () => _bookAppointment(doctor),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                  ),
                  child: Text(
                    'Book Now',
                    style: GoogleFonts.poppins(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
