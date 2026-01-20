import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:pbmc/Screens/Splash/splash.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/core/key_constants.dart';
import 'package:timezone/data/latest.dart' as tz show initializeTimeZones;
import 'package:provider/provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/local_notify.dart';
import 'core/app_settings.dart';
import 'firebase_options.dart';
import 'services/notification_listener.dart' as pbmc;
import 'package:pbmc/services/cart_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'services/health_checkin_reminder_service.dart';
import 'services/local_notification_service.dart';
import 'services/zego_call_service.dart';
import 'services/appointment_reminder_service.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  Stripe.publishableKey = publishkey;
  await Stripe.instance.applySettings();
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

  await LocalNotify.init();
  await LocalNotify.requestPermission();

  // Initialize Zego Call Service
  await ZegoCallService.init(navigatorKey);

  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user != null) {
      print('✅ User logged in, starting notification listener');
      pbmc.NotificationListener.startListening();

      // Initialize health check-in reminders (re-schedule if previously enabled)
      await LocalNotificationService.initialize();
      await HealthCheckinReminderService.initializeOnStartup();

      // Login to Zego for call invitations
      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('role') ?? '';
      final userName = await ZegoCallService.getUserDisplayName(user.uid, role);
      await ZegoCallService.login(user.uid, userName);

      // Sync appointment reminders for upcoming video/audio calls
      await AppointmentReminderService.syncUpcomingAppointments();
    } else {
      print('🛑 User logged out, stopping notification listener');
      pbmc.NotificationListener.stopListening();

      // Logout from Zego
      await ZegoCallService.logout();
    }
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettings()),
        ChangeNotifierProvider(create: (_) => CartService()),
      ],
      child: const MyApp(),
    ),
  );
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        return ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            navigatorKey: navigatorKey,
            theme: PBMCTheme.lightThemeData,
            darkTheme: PBMCTheme.darkThemeData,
            themeMode: settings.effectiveThemeMode,
            debugShowCheckedModeBanner: false,
            home: SplashScreen(),
          ),
        );
      },
    );
  }
}
