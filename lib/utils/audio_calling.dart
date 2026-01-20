import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

/// One-to-one Audio Call using ZegoUIKitPrebuiltCall.
class AudioCallingScreen extends StatelessWidget {
  final String roomId;
  final String userId;
  final String userName;

  static const int _appID = 1661836819;
  static const String _appSign =
      '49e5c15b250568db8024c1c5c31a0df910b477cec531ff7ef07e59e33eb70d2b';

  const AudioCallingScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ZegoUIKitPrebuiltCall(
        appID: _appID,
        appSign: _appSign,
        userID: userId,
        userName: userName,
        callID: roomId,
        config: ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall()
          ..topMenuBarConfig = ZegoTopMenuBarConfig(
            isVisible: true,
            buttons: const [
              ZegoMenuBarButtonName.minimizingButton,
              ZegoMenuBarButtonName.showMemberListButton,
            ],
          )
          ..bottomMenuBarConfig = ZegoBottomMenuBarConfig(
            hideAutomatically: false,
            hideByClick: false,
            buttons: const [
              ZegoMenuBarButtonName.toggleMicrophoneButton,
              ZegoMenuBarButtonName.switchAudioOutputButton,
              ZegoMenuBarButtonName.hangUpButton,
            ],
          )
          ..avatarBuilder = (context, size, user, extraInfo) => CircleAvatar(
            radius: size.width / 2,
            child: Text(
              (user?.name?.isNotEmpty == true ? user?.name![0] : '?')!
                  .toUpperCase(),
            ),
          ),
      ),
    );
  }
}
