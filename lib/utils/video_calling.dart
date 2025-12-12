import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class VideoCallingScreen extends StatelessWidget {
  final String roomId;
  final String userId;
  final String userName;

  static const int _appID = 206219535;
  static const String _appSign =
      'd9a6e5dde020f17341a67c59c491eaa980db0aef898d65ab9200c565b2a744b1';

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
              ((user?.name?.isNotEmpty ?? false) ? user!.name![0] : '?')
                  .toUpperCase(),
            ),
          ),
      ),
    );
  }
}
