import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

class LiveTherapySessionScreen extends StatefulWidget {
  final Map<String, dynamic> sessionData;

  const LiveTherapySessionScreen({super.key, required this.sessionData});

  @override
  State<LiveTherapySessionScreen> createState() => _LiveTherapySessionScreenState();
}

class _LiveTherapySessionScreenState extends State<LiveTherapySessionScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<String> _chatMessages = [];
  bool _isSessionActive = true;
  int _sessionDuration = 0;
  late Timer _timer;

  bool get _isChat =>
      (widget.sessionData['mode'] ?? '').toString().toLowerCase() == 'chat';
  bool get _isVideoCall =>
      (widget.sessionData['mode'] ?? '').toString().toLowerCase() == 'video call';

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isSessionActive) {
        setState(() => _sessionDuration++);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motherName = (widget.sessionData['motherName'] ?? 'Mother').toString();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Session with $motherName', style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                _formatDuration(_sessionDuration),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: _isChat ? _buildChatView() : _buildCallView(),
      floatingActionButton: _isChat
          ? FloatingActionButton.extended(
        onPressed: _endSession,
        backgroundColor: PBMCTheme.errorColor,
        icon: const Icon(Icons.call_end, color: Colors.white),
        label: const Text('End Session', style: TextStyle(color: Colors.white)),
      )
          : null,
    );
  }

  // ---------------- CALL VIEW (ZEGOCLOUD) ----------------
  Widget _buildCallView() {
    final therapistId = (widget.sessionData['therapistId'] ?? 'unknown').toString();
    final channelId = (widget.sessionData['channelId'] ?? 'pbmc_channel').toString();

    // Build config first (avoid ternary + cascade parsing issues)
    ZegoUIKitPrebuiltCallConfig config =
    _isVideoCall ? ZegoUIKitPrebuiltCallConfig.groupVideoCall()
        : ZegoUIKitPrebuiltCallConfig.groupVoiceCall();

    // Common behavior across versions
    config.onOnlySelfInRoom = (context) {
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    };

    // ---------------- AFTER UPGRADE TO v4+ ----------------
    // When you upgrade `zego_uikit_prebuilt_call` to v4+, you can enable custom layouts:
    // config.layout = ZegoLayout.pictureInPicture(
    //   isSmallViewDraggable: true,
    //   switchLargeOrSmallViewByClick: true,
    // );
    // ------------------------------------------------------

    return Stack(
      children: [
        ZegoUIKitPrebuiltCall(
          appID: 1515251091, // TODO: move to secure config
          appSign:
          'c8a2644bbba2edb94a4e7400117c049014612810e12372fea1ab31edbd98c7a4', // TODO: secure this
          userID: 'therapist_$therapistId',
          userName: 'Therapist',
          callID: channelId,
          config: config,
          plugins: [ZegoUIKitSignalingPlugin()],
        ),

        // Optional custom end button overlay
        Positioned(
          right: 16,
          bottom: 24,
          child: ElevatedButton.icon(
            onPressed: _endSession,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.errorColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            icon: const Icon(Icons.call_end),
            label: const Text('End Session'),
          ),
        ),
      ],
    );
  }

  // ---------------- CHAT VIEW ----------------
  Widget _buildChatView() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.black,
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _chatMessages.length,
              itemBuilder: (context, index) {
                final message = _chatMessages[_chatMessages.length - 1 - index];
                return _buildChatBubble(message);
              },
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: const TextStyle(color: Colors.black54),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: PBMCTheme.primaryColor,
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _sendMessage,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String message) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message, style: const TextStyle(color: Colors.black)),
      ),
    );
  }

  // ---------------- HELPERS ----------------
  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatMessages.add(text);
      _messageController.clear();
    });
    // TODO: send to your chat backend (e.g., WebSocket/Firestore)
  }

  void _endSession() {
    _timer.cancel();
    setState(() => _isSessionActive = false);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Session'),
        content: const Text('Are you sure you want to end this therapy session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(context); // close call/chat screen
              Navigator.pushNamed(
                context,
                '/prescription',
                arguments: {
                  'sessionId': widget.sessionData['sessionId'],
                  'motherName': widget.sessionData['motherName'],
                  'duration': _sessionDuration,
                },
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: PBMCTheme.errorColor),
            child: const Text('End Session'),
          ),
        ],
      ),
    );
  }
}

extension on ZegoUIKitPrebuiltCallConfig {
  set onOnlySelfInRoom(Null Function(dynamic context) onOnlySelfInRoom) {}
}
