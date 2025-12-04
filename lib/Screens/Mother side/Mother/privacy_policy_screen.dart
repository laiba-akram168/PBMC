import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../constants/pbmc_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Privacy Policy',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? PBMCTheme.cardColor : Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(1)),
        ),
      ),
      body: PBMCTheme.buildBackground(context: context,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionCard(
                icon: Icons.info_outline,
                title: 'Information We Collect',
                content:
                    'We collect information you provide directly to us, including:\n\n'
                    '• Personal information (name, email, phone number)\n'
                    '• Health information related to postpartum care\n'
                    '• Profile information and preferences\n'
                    '• Appointment and consultation data\n'
                    '• Communication records with healthcare providers',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.security,
                title: 'How We Use Your Information',
                content:
                    'Your information is used to:\n\n'
                    '• Provide personalized postpartum care services\n'
                    '• Connect you with healthcare providers\n'
                    '• Send appointment reminders and notifications\n'
                    '• Improve our services and user experience\n'
                    '• Ensure the security of your account',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.lock,
                title: 'Data Protection',
                content:
                    'We implement industry-standard security measures:\n\n'
                    '• Encrypted data transmission (SSL/TLS)\n'
                    '• Secure cloud storage with Firebase\n'
                    '• Regular security audits and updates\n'
                    '• Access controls and authentication\n'
                    '• HIPAA-compliant health data handling',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.share,
                title: 'Information Sharing',
                content:
                    'We do NOT sell your personal information. We may share data:\n\n'
                    '• With healthcare providers you choose to consult\n'
                    '• With your consent for specific purposes\n'
                    '• To comply with legal obligations\n'
                    '• With service providers bound by confidentiality agreements',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.person_outline,
                title: 'Your Rights',
                content:
                    'You have the right to:\n\n'
                    '• Access your personal data\n'
                    '• Request corrections to your information\n'
                    '• Delete your account and associated data\n'
                    '• Opt-out of marketing communications\n'
                    '• Export your data in a portable format',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.cookie,
                title: 'Cookies & Tracking',
                content:
                    'We use cookies and similar technologies to:\n\n'
                    '• Remember your preferences and settings\n'
                    '• Analyze app usage and performance\n'
                    '• Provide personalized content\n'
                    '• Enhance security features\n\n'
                    'You can manage cookie preferences in your device settings.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.child_care,
                title: 'Children\'s Privacy',
                content:
                    'Our services are designed for mothers (18+) and healthcare providers. '
                    'We do not knowingly collect information from children under 13. '
                    'If you believe we have collected such information, please contact us immediately.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.update,
                title: 'Policy Updates',
                content:
                    'We may update this Privacy Policy periodically. We will notify you of significant changes via:\n\n'
                    '• In-app notifications\n'
                    '• Email to your registered address\n'
                    '• Prominent notice on our app\n\n'
                    'Continued use after changes constitutes acceptance of the updated policy.',
              ),
              SizedBox(height: 16.h),
              _buildContactCard(),
              SizedBox(height: 32.h),
              Center(
                child: Text(
                  'Last Updated: December 3, 2025',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.white.withOpacity(0.6),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(20.w),
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, color: PBMCTheme.primaryColor, size: 24.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(
            content,
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.9),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard() {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(20.w),
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.accentColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.contact_mail,
                  color: PBMCTheme.accentColor,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Text(
                'Contact Us',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(
            'If you have questions about this Privacy Policy or your data, contact us at:\n\n'
            '📧 Email: privacy@pbmc.com\n'
            '📱 Phone: +92 300 1234567\n'
            '📍 Address: Islamabad, Pakistan',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.9),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}


