import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class VideoCallingScreen extends StatefulWidget {
  final String roomId;
  final String userId;
  final String userName;
  final String? remoteUserName;
  final String? remoteUserImage;

  static const int _appID = 1661836819;
  static const String _appSign =
      '49e5c15b250568db8024c1c5c31a0df910b477cec531ff7ef07e59e33eb70d2b';

  const VideoCallingScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
    this.remoteUserName,
    this.remoteUserImage,
  });

  @override
  State<VideoCallingScreen> createState() => _VideoCallingScreenState();
}

class _VideoCallingScreenState extends State<VideoCallingScreen> {
  Timer? _callTimer;
  int _callDuration = 0;

  @override
  void initState() {
    super.initState();
    _startCallTimer();
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    super.dispose();
  }

  void _startCallTimer() {
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _callDuration++;
        });
      }
    });
  }

  String _formatDuration(int seconds) {
    int hours = seconds ~/ 3600;
    int minutes = (seconds % 3600) ~/ 60;
    int secs = seconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Main Video Call Widget with built-in controls
            ZegoUIKitPrebuiltCall(
              appID: VideoCallingScreen._appID,
              appSign: VideoCallingScreen._appSign,
              userID: widget.userId,
              userName: widget.userName,
              callID: widget.roomId,
              config: ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
                ..turnOnCameraWhenJoining = true
                ..turnOnMicrophoneWhenJoining = true
                ..useSpeakerWhenJoining = true
                ..audioVideoViewConfig = ZegoPrebuiltAudioVideoViewConfig(
                  showMicrophoneStateOnView: true,
                  showCameraStateOnView: true,
                  showUserNameOnView: true,
                  useVideoViewAspectFill: true,
                )
                ..topMenuBarConfig = ZegoTopMenuBarConfig(
                  isVisible: true,
                  style: ZegoMenuBarStyle.dark,
                  buttons: const [
                    ZegoMenuBarButtonName.switchCameraButton,
                  ],
                )
                ..bottomMenuBarConfig = ZegoBottomMenuBarConfig(
                  isVisible: true,
                  style: ZegoMenuBarStyle.dark,
                  buttons: const [
                    ZegoMenuBarButtonName.toggleMicrophoneButton,
                    ZegoMenuBarButtonName.toggleCameraButton,
                    ZegoMenuBarButtonName.hangUpButton,
                    ZegoMenuBarButtonName.switchAudioOutputButton,
                    ZegoMenuBarButtonName.switchCameraButton,
                  ],
                )
                ..avatarBuilder = (context, size, user, _) => Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.shade400,
                            Colors.purple.shade400,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          (user?.name.isNotEmpty ?? false)
                              ? user!.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: size.width * 0.4,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
            ),

            // Top Bar - Call Info Overlay
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withOpacity(0.6),
                      Colors.transparent,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 50), // Space for back button area
                    // Call Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            widget.remoteUserName ?? 'Video Call',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _formatDuration(_callDuration),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 50), // Space for camera switch button
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple video call screen that uses default Zego UI controls
class SimpleVideoCallingScreen extends StatelessWidget {
  final String roomId;
  final String userId;
  final String userName;

  static const int _appID = 1661836819;
  static const String _appSign =
      '49e5c15b250568db8024c1c5c31a0df910b477cec531ff7ef07e59e33eb70d2b';

  const SimpleVideoCallingScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ZegoUIKitPrebuiltCall(
          appID: _appID,
          appSign: _appSign,
          userID: userId,
          userName: userName,
          callID: roomId,
          config: ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
            ..turnOnCameraWhenJoining = true
            ..turnOnMicrophoneWhenJoining = true
            ..useSpeakerWhenJoining = true
            ..audioVideoViewConfig = ZegoPrebuiltAudioVideoViewConfig(
              showMicrophoneStateOnView: true,
              showCameraStateOnView: true,
              showUserNameOnView: true,
              useVideoViewAspectFill: true,
            )
            ..topMenuBarConfig = ZegoTopMenuBarConfig(
              isVisible: true,
              style: ZegoMenuBarStyle.dark,
              buttons: const [
                ZegoMenuBarButtonName.minimizingButton,
                ZegoMenuBarButtonName.showMemberListButton,
              ],
            )
            ..bottomMenuBarConfig = ZegoBottomMenuBarConfig(
              isVisible: true,
              style: ZegoMenuBarStyle.dark,
              buttons: const [
                ZegoMenuBarButtonName.toggleCameraButton,
                ZegoMenuBarButtonName.switchCameraButton,
                ZegoMenuBarButtonName.hangUpButton,
                ZegoMenuBarButtonName.toggleMicrophoneButton,
                ZegoMenuBarButtonName.switchAudioOutputButton,
              ],
            )
            ..avatarBuilder = (context, size, user, _) => Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue.shade400,
                        Colors.purple.shade400,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      (user?.name.isNotEmpty ?? false)
                          ? user!.name[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size.width * 0.4,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
