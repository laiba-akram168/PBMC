import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../constants/pbmc_theme.dart';

class CaretakerProfile extends StatelessWidget {
  final Map<String, dynamic> caretaker;

  const CaretakerProfile({super.key, required this.caretaker});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              SizedBox(height: 16.h),
              const Divider(color: Colors.white24),
              _buildAboutSection(),
              const Divider(color: Colors.white24),
              _buildDetailsSection(),
              const Divider(color: Colors.white24),
              _buildSkillsSection(),
              SizedBox(height: 16.h),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: IconButton(
              icon: Icon(Icons.arrow_back, color: Colors.white, size: 24.r),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Stack(
            children: [
              Hero(
                tag: 'caretaker-${caretaker['name']}',
                child: CircleAvatar(
                  radius: 60.r,
                  backgroundImage: AssetImage(caretaker['image']),
                ),
              ),
              if (caretaker['online'])
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 24.r,
                    height: 24.r,
                    decoration: BoxDecoration(
                      color: PBMCTheme.onlineColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PBMCTheme.cardColor,
                        width: 3.r,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'ON',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(
            caretaker['name'],
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (caretaker['verified'])
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, color: Colors.blue[400], size: 16.r),
                  SizedBox(width: 4.w),
                  Text(
                    'Verified Caretaker',
                    style: TextStyle(
                      color: Colors.blue[400],
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About', style: _sectionTitleStyle()),
        SizedBox(height: 8.h),
        Text(
          '${caretaker['experience']} of experience with ${caretaker['reviews']}+ positive reviews. Specializing in ${(caretaker['skills'] as List<String>).join(', ')}.',
          style: _sectionContentStyle(),
        ),
      ],
    );
  }

  Widget _buildDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Details', style: _sectionTitleStyle()),
        SizedBox(height: 8.h),
        _buildDetailRow(Icons.attach_money, 'Rate', 'PKR ${caretaker['price']}/hr'),
        _buildDetailRow(Icons.location_on, 'Location', caretaker['location']),
        _buildDetailRow(Icons.star, 'Rating', '${caretaker['rating']} (${caretaker['reviews']} reviews)'),
        _buildDetailRow(Icons.work, 'Experience', caretaker['experience']),
        _buildDetailRow(Icons.language, 'Languages', (caretaker['languages'] as List<String>).join(', ')),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        children: [
          Icon(icon, size: 20.r, color: PBMCTheme.secondaryColor),
          SizedBox(width: 12.w),
          Text(label, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14.sp)),
          const Spacer(),
          Text(value, style: TextStyle(color: Colors.white70, fontSize: 14.sp)),
        ],
      ),
    );
  }

  Widget _buildSkillsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Skills', style: _sectionTitleStyle()),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: (caretaker['skills'] as List<String>)
              .map((skill) => Chip(
            label: Text(skill, style: TextStyle(color: Colors.white, fontSize: 12.sp)),
            backgroundColor: PBMCTheme.secondaryColor.withValues(alpha: 0.3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
          ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              side: BorderSide(color: PBMCTheme.secondaryColor),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.message, color: Colors.white, size: 18.r),
                SizedBox(width: 8.w),
                Text('Message', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
              ],
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
              padding: EdgeInsets.symmetric(vertical: 16.h),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_today, color: Colors.white, size: 18.r),
                SizedBox(width: 8.w),
                Text('Book Now', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  TextStyle _sectionTitleStyle() {
    return TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white);
  }

  TextStyle _sectionContentStyle() {
    return TextStyle(color: Colors.white70, fontSize: 14.sp);
  }
}
