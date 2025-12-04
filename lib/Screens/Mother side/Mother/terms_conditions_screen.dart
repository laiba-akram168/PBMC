import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../constants/pbmc_theme.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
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
                icon: Icons.check_circle_outline,
                title: 'Acceptance of Terms',
                content:
                    'By accessing and using the PBMC (Postpartum & Baby Medical Care) application, you agree to be bound by these Terms and Conditions. '
                    'If you do not agree with any part of these terms, please do not use our services.\n\n'
                    'These terms apply to all users including mothers, healthcare providers, and caretakers.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.account_circle,
                title: 'User Account',
                content:
                    'To use our services, you must:\n\n'
                    '• Be at least 18 years old\n'
                    '• Provide accurate and complete information\n'
                    '• Maintain the security of your account\n'
                    '• Notify us immediately of unauthorized access\n'
                    '• Accept responsibility for all activities under your account\n\n'
                    'We reserve the right to suspend or terminate accounts that violate these terms.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.medical_services,
                title: 'Medical Disclaimer',
                content:
                    'IMPORTANT: PBMC provides information and connects you with healthcare providers, but:\n\n'
                    '• We do NOT provide medical advice, diagnosis, or treatment\n'
                    '• Information on the app is for educational purposes only\n'
                    '• Always consult qualified healthcare professionals\n'
                    '• In emergencies, call emergency services immediately\n'
                    '• We are not liable for medical decisions made using our platform',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.rule,
                title: 'User Conduct',
                content:
                    'You agree NOT to:\n\n'
                    '• Provide false or misleading information\n'
                    '• Impersonate others or misrepresent affiliations\n'
                    '• Harass, abuse, or harm other users\n'
                    '• Upload malicious content or viruses\n'
                    '• Violate any applicable laws or regulations\n'
                    '• Attempt to access unauthorized areas\n'
                    '• Use the app for commercial purposes without permission',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.schedule,
                title: 'Appointments & Consultations',
                content:
                    'For appointments and consultations:\n\n'
                    '• Appointments are subject to provider availability\n'
                    '• You must arrive on time for scheduled appointments\n'
                    '• Cancellations should be made at least 24 hours in advance\n'
                    '• We are not responsible for missed appointments\n'
                    '• Payment policies are set by individual providers\n'
                    '• Consultation quality depends on provider expertise',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.copyright,
                title: 'Intellectual Property',
                content:
                    'All content, features, and functionality of PBMC are owned by us and protected by:\n\n'
                    '• Copyright laws\n'
                    '• Trademark laws\n'
                    '• Other intellectual property rights\n\n'
                    'You may not copy, modify, distribute, or create derivative works without our written permission.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.payment,
                title: 'Payments & Refunds',
                content:
                    'Regarding payments:\n\n'
                    '• Prices are subject to change without notice\n'
                    '• Payment is required at the time of booking\n'
                    '• Refund policies vary by service provider\n'
                    '• We use secure third-party payment processors\n'
                    '• You are responsible for any applicable taxes\n'
                    '• Disputes should be raised within 30 days',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.block,
                title: 'Limitation of Liability',
                content:
                    'To the fullest extent permitted by law:\n\n'
                    '• We provide services "as is" without warranties\n'
                    '• We are not liable for indirect or consequential damages\n'
                    '• Our liability is limited to the amount you paid us\n'
                    '• We are not responsible for third-party content or services\n'
                    '• We do not guarantee uninterrupted or error-free service',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.gavel,
                title: 'Dispute Resolution',
                content:
                    'In case of disputes:\n\n'
                    '• First attempt to resolve through direct communication\n'
                    '• Mediation may be required before legal action\n'
                    '• Governing law: Laws of Pakistan\n'
                    '• Jurisdiction: Courts of Islamabad, Pakistan\n'
                    '• Arbitration may be used for certain disputes',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.notifications_active,
                title: 'Changes to Terms',
                content:
                    'We reserve the right to modify these terms at any time. Changes will be effective immediately upon posting. '
                    'Your continued use of the app after changes constitutes acceptance of the new terms.\n\n'
                    'Material changes will be notified via email or in-app notification.',
              ),
              SizedBox(height: 16.h),
              _buildSectionCard(
                icon: Icons.cancel,
                title: 'Termination',
                content:
                    'We may terminate or suspend your account:\n\n'
                    '• For violation of these terms\n'
                    '• For fraudulent or illegal activity\n'
                    '• At our discretion with or without notice\n\n'
                    'You may terminate your account at any time through the app settings. '
                    'Upon termination, your right to use the services ceases immediately.',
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
                  color: PBMCTheme.secondaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, color: PBMCTheme.secondaryColor, size: 24.sp),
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
                  color: const Color(0xFF4BA869).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.contact_support,
                  color: const Color(0xFF4BA869),
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Text(
                'Questions?',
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
            'If you have questions about these Terms & Conditions, please contact us:\n\n'
            '📧 Email: legal@pbmc.com\n'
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


