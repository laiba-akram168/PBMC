import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../constants/pbmc_theme.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  Future<void> _launchEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@pbmc.com',
      query: 'subject=Support Request',
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    }
  }

  Future<void> _launchPhone() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '+923001234567');
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Help & Support',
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
      body: PBMCTheme.buildBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick Contact Cards
              Row(
                children: [
                  Expanded(
                    child: _buildQuickContactCard(
                      icon: Icons.email,
                      title: 'Email Us',
                      subtitle: 'support@pbmc.com',
                      onTap: _launchEmail,
                      color: const Color(0xFF425E9A),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _buildQuickContactCard(
                      icon: Icons.phone,
                      title: 'Call Us',
                      subtitle: '+92 300 1234567',
                      onTap: _launchPhone,
                      color: const Color(0xFF4BA869),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24.h),

              // FAQ Section
              Text(
                'Frequently Asked Questions',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 16.h),

              _buildFAQCard(
                question: 'How do I book an appointment?',
                answer:
                    'Navigate to the Health Check-in section from your dashboard, '
                    'select a doctor or therapist, choose an available time slot, '
                    'and confirm your booking. You\'ll receive a confirmation notification.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'How do I cancel or reschedule an appointment?',
                answer:
                    'Go to your upcoming appointments, tap on the appointment you wish to modify, '
                    'and select either Cancel or Reschedule. Please note that cancellations '
                    'should be made at least 24 hours in advance when possible.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'Is my health information secure?',
                answer:
                    'Yes! We use industry-standard encryption (SSL/TLS) to protect your data. '
                    'All health information is stored securely on Firebase with HIPAA-compliant '
                    'protocols. Your data is never shared without your explicit consent.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'How do I find a caretaker?',
                answer:
                    'Visit the Caretaker section from your dashboard. You can browse available '
                    'caretakers, view their profiles, ratings, and experience. Select a caretaker '
                    'and send a hire request with your requirements.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'What is the Recovery Plan feature?',
                answer:
                    'The Recovery Plan connects you with nutritionists and provides personalized '
                    'postpartum recovery guidance, including nutrition plans, exercise recommendations, '
                    'and wellness tracking to support your postpartum journey.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'How do I reset my password?',
                answer:
                    'Go to Settings > Change Password, or use the "Forgot Password" link on the '
                    'login screen. You can reset your password via email or phone number verification.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'Can I access the app offline?',
                answer:
                    'Some features require an internet connection, such as booking appointments '
                    'and real-time consultations. However, you can view previously loaded content '
                    'and your profile information offline.',
              ),
              SizedBox(height: 12.h),

              _buildFAQCard(
                question: 'How do I track my hydration and health metrics?',
                answer:
                    'Use the Hydration Tracker on your dashboard to log daily water intake. '
                    'For detailed health metrics, visit the Health Check-in section where you can '
                    'track weight, mood, symptoms, and other postpartum indicators.',
              ),
              SizedBox(height: 24.h),

              // Support Topics
              Text(
                'Support Topics',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 16.h),

              _buildSupportTopicCard(
                icon: Icons.account_circle,
                title: 'Account Issues',
                description:
                    'Login problems, account verification, profile updates',
                onTap: () => _showComingSoonDialog(context),
              ),
              SizedBox(height: 12.h),

              _buildSupportTopicCard(
                icon: Icons.payment,
                title: 'Payments & Billing',
                description: 'Payment methods, refunds, billing questions',
                onTap: () => _showComingSoonDialog(context),
              ),
              SizedBox(height: 12.h),

              _buildSupportTopicCard(
                icon: Icons.bug_report,
                title: 'Report a Bug',
                description: 'Technical issues, app crashes, errors',
                onTap: () => _showComingSoonDialog(context),
              ),
              SizedBox(height: 12.h),

              _buildSupportTopicCard(
                icon: Icons.feedback,
                title: 'Feedback & Suggestions',
                description: 'Share your ideas to improve PBMC',
                onTap: () => _showComingSoonDialog(context),
              ),
              SizedBox(height: 32.h),

              // Emergency Info
              _buildEmergencyCard(),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickContactCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
  }) {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28.sp),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQCard({required String question, required String answer}) {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(
          question,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        iconColor: PBMCTheme.primaryColor,
        collapsedIconColor: Colors.white.withOpacity(0.7),
        children: [
          Padding(
            padding: EdgeInsets.only(top: 8.h, bottom: 8.h),
            child: Text(
              answer,
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.white.withOpacity(0.85),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportTopicCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: PBMCTheme.accentColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(icon, color: PBMCTheme.accentColor, size: 24.sp),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withOpacity(0.5),
              size: 16.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyCard() {
    return PBMCTheme.glassCard(
      padding: EdgeInsets.all(20.w),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emergency, color: Colors.red[300], size: 32.sp),
          ),
          SizedBox(height: 16.h),
          Text(
            'Emergency?',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'For medical emergencies, please contact emergency services immediately:',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            '☎️ Emergency: 1122\n🏥 Ambulance: 115',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.red[300],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showComingSoonDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? PBMCTheme.cardColor : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        title: Text(
          'Coming Soon',
          style: TextStyle(color: Colors.white, fontSize: 20.sp),
        ),
        content: Text(
          'This feature will be available soon. For now, please contact us directly via email or phone.',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 14.sp,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: PBMCTheme.primaryColor)),
          ),
        ],
      ),
    );
  }
}

