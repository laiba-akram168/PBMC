import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // You can handle the background message here, e.g. show a notification
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  bool _initialized = false;
  bool _bgHandlerRegistered = false;
  Future<void>? _initFuture;
  Future<void>? _permFuture;

  Future<void> init() {
    _initFuture ??= _initInternal();
    return _initFuture!;
  }

  /// Returns the FCM token for the current device
  Future<String?> getToken() async {
    await init();
    return await FirebaseMessaging.instance.getToken();
  }

  Future<void> _initInternal() async {
    await Firebase.initializeApp();
    if (!_bgHandlerRegistered) {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      _bgHandlerRegistered = true;
    }
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    _initialized = true;
  }

  Future<void> requestPermissionsIfNeeded() {
    _permFuture ??= _requestPermissionsInternal();
    return _permFuture!;
  }

  Future<void> _requestPermissionsInternal() async {
    if (!_initialized) await init();
    if (Platform.isIOS) {
      await FirebaseMessaging.instance.requestPermission(
        alert: true, badge: true, sound: true, provisional: false,
      );
    } else if (Platform.isAndroid) {
      await FirebaseMessaging.instance.requestPermission();
    }
  }
}

