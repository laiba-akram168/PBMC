import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

class ZegoCallService {
  static const int appID = 1661836819;
  static const String appSign = '49e5c15b250568db8024c1c5c31a0df910b477cec531ff7ef07e59e33eb70d2b';

  static Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    ZegoUIKitPrebuiltCallInvitationService().setNavigatorKey(navigatorKey);
  }

  static Future<void> login(String userID, String userName) async {
    await ZegoUIKitPrebuiltCallInvitationService().init(
      appID: appID,
      appSign: appSign,
      userID: userID,
      userName: userName,
      plugins: [ZegoUIKitSignalingPlugin()],
    );
  }

  static Future<void> logout() async {
    await ZegoUIKitPrebuiltCallInvitationService().uninit();
  }

  static Future<String> getUserDisplayName(String uid, String role) async {
    try {
      if (role == 'mother') {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = doc.data();
        return '${data?['firstName'] ?? ''} ${data?['lastName'] ?? ''}'.trim();
      } else if (role == 'caretaker') {
        final doc = await FirebaseFirestore.instance.collection('caretaker_registration').doc(uid).get();
        final data = doc.data();
        return '${data?['firstName'] ?? ''} ${data?['lastName'] ?? ''}'.trim();
      } else if (role == 'doctor') {
        final doc = await FirebaseFirestore.instance.collection('Doctors').doc(uid).get();
        final data = doc.data();
        return '${data?['name'] ?? data?['firstName'] ?? ''} ${data?['lastName'] ?? ''}'.trim();
      }
    } catch (e) {
      print('Error getting user name: $e');
    }
    return 'User';
  }
}
