import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  static const String _languageKey = 'language';
  static const String _themeKey = 'theme';
  static const String _notificationsKey = 'notifications';
  static const String _emailNotificationsKey = 'email_notifications';
  static const String _smsNotificationsKey = 'sms_notifications';

  String _language = 'en';
  String _themeMode = 'Dark';
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;

  String get language => _language;
  String get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get emailNotifications => _emailNotifications;
  bool get smsNotifications => _smsNotifications;

  // Get actual theme mode considering system setting
  ThemeMode get effectiveThemeMode {
    switch (_themeMode) {
      case 'Light':
        return ThemeMode.light;
      case 'Dark':
        return ThemeMode.dark;
      case 'System':
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }

  // Check if dark mode should be used based on current context
  bool isDarkMode(BuildContext context) {
    if (_themeMode == 'System') {
      return MediaQuery.of(context).platformBrightness == Brightness.dark;
    }
    return _themeMode == 'Dark';
  }

  AppSettings() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString(_languageKey) ?? 'en';
    _themeMode = prefs.getString(_themeKey) ?? 'Dark';
    _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
    _emailNotifications = prefs.getBool(_emailNotificationsKey) ?? true;
    _smsNotifications = prefs.getBool(_smsNotificationsKey) ?? false;
    print('📱 Settings loaded - Language: $_language, Theme: $_themeMode');
    notifyListeners();
  }

  Future<void> setLanguage(String language) async {
    print('🌐 Setting language to: $language');
    _language = language;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language);
    print('✅ Language saved and notifying listeners');
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    print('🎨 Setting theme to: $mode');
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
    print('✅ Theme saved: $_themeMode, effective: $effectiveThemeMode');
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsKey, enabled);
    notifyListeners();
  }

  Future<void> setEmailNotifications(bool enabled) async {
    _emailNotifications = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_emailNotificationsKey, enabled);
    notifyListeners();
  }

  Future<void> setSmsNotifications(bool enabled) async {
    _smsNotifications = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_smsNotificationsKey, enabled);
    notifyListeners();
  }
}
