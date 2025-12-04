class AppLocalizations {
  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // Dashboard
      'welcome_back': 'Welcome back,',
      'recovery_status': 'Your Recovery Status',
      'day_postpartum': 'Day',
      'postpartum': 'Postpartum',
      'complete': 'complete',
      'hydration_tracker': 'Hydration Tracker',
      'glasses': 'glasses',
      'goal': 'Goal',
      'quick_actions': 'Quick Actions',
      'recovery_plan': 'Recovery Plan',
      'health_checkin': 'Health Check-in',
      'caretaker': 'Caretaker',
      'blogs': 'Blogs',
      'upcoming_appointments': 'Upcoming Appointments',
      'view_all': 'View All',
      'no_appointments': 'No upcoming appointments.',

      // Settings
      'settings': 'Settings',
      'profile': 'Profile',
      'notifications': 'Notifications',
      'push_notifications': 'Push Notifications',
      'email_notifications': 'Email Notifications',
      'sms_notifications': 'SMS Notifications',
      'preferences': 'Preferences',
      'language': 'Language',
      'theme': 'Theme',
      'account': 'Account',
      'change_password': 'Change Password',
      'privacy_policy': 'Privacy Policy',
      'terms_conditions': 'Terms & Conditions',
      'help_support': 'Help & Support',
      'logout': 'Logout',
      'logout_confirm': 'Are you sure you want to logout?',
      'cancel': 'Cancel',
      'edit': 'Edit',

      // Theme Options
      'light': 'Light',
      'dark': 'Dark',
      'system': 'System',

      // Common
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      'ok': 'OK',
    },
    'ur': {
      // Dashboard
      'welcome_back': 'خوش آمدید،',
      'recovery_status': 'آپ کی بحالی کی حیثیت',
      'day_postpartum': 'دن',
      'postpartum': 'بعد از پیدائش',
      'complete': 'مکمل',
      'hydration_tracker': 'ہائیڈریشن ٹریکر',
      'glasses': 'گلاس',
      'goal': 'ہدف',
      'quick_actions': 'فوری اقدامات',
      'recovery_plan': 'بحالی کا منصوبہ',
      'health_checkin': 'صحت کی جانچ',
      'caretaker': 'نگہداشت کرنے والا',
      'blogs': 'بلاگز',
      'upcoming_appointments': 'آنے والی ملاقاتیں',
      'view_all': 'سب دیکھیں',
      'no_appointments': 'کوئی آنے والی ملاقاتیں نہیں۔',

      // Settings
      'settings': 'ترتیبات',
      'profile': 'پروفائل',
      'notifications': 'اطلاعات',
      'push_notifications': 'پش اطلاعات',
      'email_notifications': 'ای میل اطلاعات',
      'sms_notifications': 'ایس ایم ایس اطلاعات',
      'preferences': 'ترجیحات',
      'language': 'زبان',
      'theme': 'تھیم',
      'account': 'اکاؤنٹ',
      'change_password': 'پاس ورڈ تبدیل کریں',
      'privacy_policy': 'رازداری کی پالیسی',
      'terms_conditions': 'شرائط و ضوابط',
      'help_support': 'مدد اور سپورٹ',
      'logout': 'لاگ آؤٹ',
      'logout_confirm': 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
      'cancel': 'منسوخ کریں',
      'edit': 'ترمیم',

      // Theme Options
      'light': 'روشن',
      'dark': 'تاریک',
      'system': 'سسٹم',

      // Common
      'loading': 'لوڈ ہو رہا ہے...',
      'error': 'خرابی',
      'success': 'کامیابی',
      'ok': 'ٹھیک ہے',
    },
    'ar': {
      // Dashboard
      'welcome_back': 'مرحبا بك،',
      'recovery_status': 'حالة التعافي الخاصة بك',
      'day_postpartum': 'يوم',
      'postpartum': 'بعد الولادة',
      'complete': 'مكتمل',
      'hydration_tracker': 'متتبع الترطيب',
      'glasses': 'أكواب',
      'goal': 'الهدف',
      'quick_actions': 'إجراءات سريعة',
      'recovery_plan': 'خطة التعافي',
      'health_checkin': 'فحص صحي',
      'caretaker': 'مقدم الرعاية',
      'blogs': 'المدونات',
      'upcoming_appointments': 'المواعيد القادمة',
      'view_all': 'عرض الكل',
      'no_appointments': 'لا توجد مواعيد قادمة.',

      // Settings
      'settings': 'الإعدادات',
      'profile': 'الملف الشخصي',
      'notifications': 'الإشعارات',
      'push_notifications': 'إشعارات الدفع',
      'email_notifications': 'إشعارات البريد الإلكتروني',
      'sms_notifications': 'إشعارات الرسائل القصيرة',
      'preferences': 'التفضيلات',
      'language': 'اللغة',
      'theme': 'السمة',
      'account': 'الحساب',
      'change_password': 'تغيير كلمة المرور',
      'privacy_policy': 'سياسة الخصوصية',
      'terms_conditions': 'الشروط والأحكام',
      'help_support': 'المساعدة والدعم',
      'logout': 'تسجيل الخروج',
      'logout_confirm': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'cancel': 'إلغاء',
      'edit': 'تعديل',

      // Theme Options
      'light': 'فاتح',
      'dark': 'داكن',
      'system': 'النظام',

      // Common
      'loading': 'جار التحميل...',
      'error': 'خطأ',
      'success': 'نجاح',
      'ok': 'حسنا',
    },
  };

  final String languageCode;

  AppLocalizations(this.languageCode);

  static AppLocalizations of(String language) {
    // Language is already a code (en, ur, ar), not a full name
    return AppLocalizations(language);
  }

  String translate(String key) {
    return _localizedValues[languageCode]?[key] ?? key;
  }

  String get welcomeBack => translate('welcome_back');
  String get recoveryStatus => translate('recovery_status');
  String get dayPostpartum => translate('day_postpartum');
  String get postpartum => translate('postpartum');
  String get complete => translate('complete');
  String get hydrationTracker => translate('hydration_tracker');
  String get glasses => translate('glasses');
  String get goal => translate('goal');
  String get quickActions => translate('quick_actions');
  String get recoveryPlan => translate('recovery_plan');
  String get healthCheckin => translate('health_checkin');
  String get caretaker => translate('caretaker');
  String get blogs => translate('blogs');
  String get upcomingAppointments => translate('upcoming_appointments');
  String get viewAll => translate('view_all');
  String get noAppointments => translate('no_appointments');

  // Settings
  String get settings => translate('settings');
  String get profile => translate('profile');
  String get notifications => translate('notifications');
  String get pushNotifications => translate('push_notifications');
  String get emailNotifications => translate('email_notifications');
  String get smsNotifications => translate('sms_notifications');
  String get preferences => translate('preferences');
  String get language => translate('language');
  String get theme => translate('theme');
  String get account => translate('account');
  String get changePassword => translate('change_password');
  String get privacyPolicy => translate('privacy_policy');
  String get termsConditions => translate('terms_conditions');
  String get helpSupport => translate('help_support');
  String get logout => translate('logout');
  String get logoutConfirm => translate('logout_confirm');
  String get cancel => translate('cancel');
  String get edit => translate('edit');

  // Theme
  String get light => translate('light');
  String get dark => translate('dark');
  String get system => translate('system');

  // Common
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get ok => translate('ok');
}
