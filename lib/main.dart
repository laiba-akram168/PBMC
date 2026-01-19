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
import 'core/local_notify.dart';
import 'core/app_settings.dart';
import 'firebase_options.dart';
import 'services/notification_listener.dart' as pbmc;
import 'package:pbmc/services/cart_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'services/health_checkin_reminder_service.dart';
import 'services/local_notification_service.dart';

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

  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user != null) {
      print('✅ User logged in, starting notification listener');
      pbmc.NotificationListener.startListening();

      // Initialize health check-in reminders (re-schedule if previously enabled)
      await LocalNotificationService.initialize();
      await HealthCheckinReminderService.initializeOnStartup();
    } else {
      print('🛑 User logged out, stopping notification listener');
      pbmc.NotificationListener.stopListening();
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
