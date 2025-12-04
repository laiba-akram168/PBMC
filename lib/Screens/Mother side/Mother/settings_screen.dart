import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import '../auth/login.dart';
import '../auth/doctorForgetPass.dart';
import 'privacy_policy_screen.dart';
import 'terms_conditions_screen.dart';
import 'help_support_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = true;
  String? _userName;
  String? _userEmail;
  String? _userPhone;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = Provider.of<AppSettings>(context, listen: false);
    // Settings are already loaded in AppSettings constructor
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data()!;
        setState(() {
          _userName = '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'
              .trim();
          _userEmail = data['email'] ?? user.email;
          _userPhone = data['phone'] ?? '';
          _isLoading = false;
        });
      } else {
        setState(() {
          _userEmail = user.email;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PBMCTheme.cardColor
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        title: Text(
          'Logout',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 16.sp,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              'Logout',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  String _getLanguageDisplay(String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'ur':
        return 'اردو';
      case 'ar':
        return 'العربية';
      default:
        return 'English';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        final localizations = AppLocalizations.of(settings.language);
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              localizations.settings,
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF2A1E33),
              ),
            ),
            backgroundColor: isDark ? PBMCTheme.cardColor : Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(
              color: isDark ? Colors.white : PBMCTheme.primaryColor,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(1)),
            ),
          ),
          body: PBMCTheme.buildBackground(
            context: context,
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: isDark ? Colors.white : PBMCTheme.primaryColor,
                    ),
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profile Section
                        _buildSectionTitle(localizations.profile, isDark),
                        SizedBox(height: 12.h),
                        _buildProfileCard(isDark, localizations),
                        SizedBox(height: 24.h),

                        // Notifications Section
                        _buildSectionTitle(localizations.notifications, isDark),
                        SizedBox(height: 12.h),
                        _buildNotificationSettings(
                          settings,
                          isDark,
                          localizations,
                        ),
                        SizedBox(height: 24.h),

                        // Preferences Section
                        _buildSectionTitle(localizations.preferences, isDark),
                        SizedBox(height: 12.h),
                        _buildPreferences(settings, isDark, localizations),
                        SizedBox(height: 24.h),

                        // Account Section
                        _buildSectionTitle(localizations.account, isDark),
                        SizedBox(height: 12.h),
                        _buildAccountOptions(isDark, localizations),
                        SizedBox(height: 24.h),

                        // Logout Button
                        _buildLogoutButton(isDark, localizations),
                        SizedBox(height: 32.h),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 20.sp,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white : const Color(0xFF2A1E33),
      ),
    );
  }

  Widget _buildProfileCard(bool isDark, AppLocalizations localizations) {
    return PBMCTheme.glassCard(
      context: context,
      padding: EdgeInsets.all(20.w),
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          Container(
            width: 60.w,
            height: 60.w,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [PBMCTheme.primaryColor, PBMCTheme.secondaryColor],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
              size: 30.sp,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _userName ?? 'User',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
                SizedBox(height: 4.h),
                if (_userEmail != null)
                  Text(
                    _userEmail!,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                if (_userPhone != null && _userPhone!.isNotEmpty)
                  Text(
                    _userPhone!,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: PBMCTheme.primaryColor),
            onPressed: () {
              // TODO: Navigate to edit profile
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Edit profile coming soon')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationSettings(
    AppSettings settings,
    bool isDark,
    AppLocalizations localizations,
  ) {
    return PBMCTheme.glassCard(
      context: context,
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          _buildSwitchTile(
            localizations.pushNotifications,
            settings.notificationsEnabled,
            (value) => settings.setNotificationsEnabled(value),
            Icons.notifications,
            isDark,
          ),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildSwitchTile(
            localizations.emailNotifications,
            settings.emailNotifications,
            (value) => settings.setEmailNotifications(value),
            Icons.email,
            isDark,
          ),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildSwitchTile(
            localizations.smsNotifications,
            settings.smsNotifications,
            (value) => settings.setSmsNotifications(value),
            Icons.sms,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    bool value,
    Function(bool) onChanged,
    IconData icon,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: PBMCTheme.primaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, color: PBMCTheme.cardColor, size: 20.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16.sp,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: PBMCTheme.primaryColor,
          activeTrackColor: PBMCTheme.primaryColor.withOpacity(0.5),
        ),
      ],
    );
  }

  Widget _buildPreferences(
    AppSettings settings,
    bool isDark,
    AppLocalizations localizations,
  ) {
    return PBMCTheme.glassCard(
      context: context,
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          _buildDropdownTile(
            localizations.language,
            _getLanguageDisplay(settings.language),
            ['English', 'اردو', 'العربية'],
            (value) {
              if (value != null) {
                String langCode = 'en';
                if (value == 'اردو')
                  langCode = 'ur';
                else if (value == 'العربية')
                  langCode = 'ar';
                settings.setLanguage(langCode);
              }
            },
            Icons.language,
            isDark,
          ),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildDropdownTile(
            localizations.theme,
            settings.themeMode,
            ['Light', 'Dark', 'System'],
            (value) {
              if (value != null) {
                settings.setThemeMode(value);
              }
            },
            Icons.palette,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    List<String> items,
    Function(String?) onChanged,
    IconData icon,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: PBMCTheme.secondaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, color: PBMCTheme.secondaryColor, size: 20.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16.sp,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
        ),
        DropdownButton<String>(
          value: value,
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(item, style: TextStyle(fontSize: 14.sp)),
            );
          }).toList(),
          onChanged: onChanged,
          dropdownColor: PBMCTheme.cardColor,
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontSize: 14.sp,
          ),
          underline: const SizedBox(),
          icon: Icon(
            Icons.arrow_drop_down,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildAccountOptions(bool isDark, AppLocalizations localizations) {
    return PBMCTheme.glassCard(
      context: context,
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          _buildOptionTile(localizations.changePassword, Icons.lock, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
            );
          }, isDark),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildOptionTile(localizations.privacyPolicy, Icons.privacy_tip, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
            );
          }, isDark),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildOptionTile(
            localizations.termsConditions,
            Icons.description,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TermsConditionsScreen(),
                ),
              );
            },
            isDark,
          ),
          Divider(color: Colors.white.withOpacity(0.1), height: 24.h),
          _buildOptionTile(localizations.helpSupport, Icons.help, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
            );
          }, isDark),
        ],
      ),
    );
  }

  Widget _buildOptionTile(
    String title,
    IconData icon,
    VoidCallback onTap,
    bool isDark,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: const Color(0xFF425E9A).withOpacity(0.2),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(icon, color: const Color(0xFF425E9A), size: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  color: isDark ? Colors.white : const Color(0xFF2A1E33),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: (isDark ? Colors.white : const Color(0xFF2A1E33))
                  .withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton(bool isDark, AppLocalizations localizations) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout),
        label: Text(
          localizations.logout,
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.withOpacity(0.8),
          foregroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
          padding: EdgeInsets.symmetric(vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          elevation: 5,
        ),
      ),
    );
  }
}
