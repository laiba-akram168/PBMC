import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class VideoCallingScreen extends StatelessWidget {
  final String roomId;
  final String userId;
  final String userName;

  static const int _appID = 1515251091;
  static const String _appSign =
      'c8a2644bbba2edb94a4e7400117c049014612810e12372fea1ab31edbd98c7a4';

  const VideoCallingScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ZegoUIKitPrebuiltCall(
        appID: _appID,
        appSign: _appSign,
        userID: userId,
        userName: userName,
        callID: roomId,
        config: ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
          ..turnOnCameraWhenJoining = true
          ..useSpeakerWhenJoining = true
          ..topMenuBarConfig = ZegoTopMenuBarConfig(
            isVisible: true,
            buttons: const [
              ZegoMenuBarButtonName.minimizingButton,
              ZegoMenuBarButtonName.showMemberListButton,
              ZegoMenuBarButtonName.switchCameraButton,
            ],
          )
          ..bottomMenuBarConfig = ZegoBottomMenuBarConfig(
            buttons: const [
              ZegoMenuBarButtonName.toggleCameraButton,
              ZegoMenuBarButtonName.toggleMicrophoneButton,
              ZegoMenuBarButtonName.switchAudioOutputButton,
              ZegoMenuBarButtonName.hangUpButton,
            ],
          )
          ..avatarBuilder = (context, size, user, _) => CircleAvatar(
            radius: size.width / 2,
            child: Text(
              ((user?.name?.isNotEmpty ?? false)
                  ? user!.name![0]
                  : '?')
                  .toUpperCase(),
            ),
          ),
      ),
    );
  }
}
