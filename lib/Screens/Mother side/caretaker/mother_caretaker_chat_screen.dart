import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';
import '../../../constants/pbmc_theme.dart';

class MotherCaretakerChatScreen extends StatefulWidget {
  final String caretakerUid;
  final String caretakerName;
  const MotherCaretakerChatScreen({
    Key? key,
    required this.caretakerUid,
    required this.caretakerName,
    required String caretakerProfileUrl,
  }) : super(key: key);

  @override
  State<MotherCaretakerChatScreen> createState() =>
      _MotherCaretakerChatScreenState();
}

class _MotherCaretakerChatScreenState extends State<MotherCaretakerChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  late String _motherUid;
  late String _chatId;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _motherUid = FirebaseAuth.instance.currentUser!.uid;
    _chatId = _generateChatId(_motherUid, widget.caretakerUid);
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _generateChatId(String motherUid, String caretakerUid) {
    return motherUid.compareTo(caretakerUid) < 0
        ? '${motherUid}_$caretakerUid'
        : '${caretakerUid}_$motherUid';
  }

  void _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    final msgData = {
      'senderUid': _motherUid,
      'receiverUid': widget.caretakerUid,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .collection('messages')
        .add(msgData);

    await FirebaseFirestore.instance.collection('chats').doc(_chatId).set({
      'motherUid': _motherUid,
      'caretakerUid': widget.caretakerUid,
      'participants': [_motherUid, widget.caretakerUid],
      'lastMessage': text,
      'lastTimestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _msgController.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final time = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.caretakerName,
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 16.sp,
              ),
            ),
            Text(
              'Online',
              style: TextStyle(
                color: Colors.green,
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          // Audio call button
          ZegoSendCallInvitationButton(
            isVideoCall: false,
            invitees: [
              ZegoUIKitUser(
                id: widget.caretakerUid,
                name: widget.caretakerName,
              ),
            ],
            iconSize: const Size(40, 40),
            buttonSize: const Size(50, 50),
            icon: ButtonIcon(
              icon: const Icon(Icons.call, color: PBMCTheme.primaryColor),
            ),
          ),
          // Video call button
          ZegoSendCallInvitationButton(
            isVideoCall: true,
            invitees: [
              ZegoUIKitUser(
                id: widget.caretakerUid,
                name: widget.caretakerName,
              ),
            ],
            iconSize: const Size(40, 40),
            buttonSize: const Size(50, 50),
            icon: ButtonIcon(
              icon: const Icon(Icons.videocam, color: PBMCTheme.primaryColor),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline, color: PBMCTheme.primaryColor),
            onPressed: () {},
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [PBMCTheme.cardColor, PBMCTheme.primaryColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            // Messages
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(_chatId)
                    .collection('messages')
                    .orderBy('timestamp', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          PBMCTheme.primaryColor,
                        ),
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 60.r,
                            color: Colors.white30,
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            'Start a conversation',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 14.sp,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final msg = docs[index].data() as Map<String, dynamic>;
                      final isMe = msg['senderUid'] == _motherUid;
                      final timestamp = msg['timestamp'] as Timestamp?;

                      return _buildMessageBubble(
                        text: msg['text'] ?? '',
                        isMe: isMe,
                        timestamp: timestamp,
                      );
                    },
                  );
                },
              ),
            ),
            // Input Area
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                border: Border(top: BorderSide(color: Colors.white24)),
              ),
              child: Padding(
                padding: EdgeInsets.all(12.r),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(24.r),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: TextField(
                            controller: _msgController,
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 14.sp,
                            ),
                            maxLines: null,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              hintText: 'Type message...',
                              hintStyle: TextStyle(
                                color: Colors.black54,
                                fontSize: 13.sp,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10.h,
                              ),
                            ),
                            onSubmitted: (_) {
                              if (_msgController.text.isNotEmpty) {
                                _sendMessage();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            PBMCTheme.primaryColor,
                            PBMCTheme.secondaryColor,
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.send_rounded,
                          color: Colors.black,
                          size: 20.sp,
                        ),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble({
    required String text,
    required bool isMe,
    required Timestamp? timestamp,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                gradient: isMe
                    ? LinearGradient(
                        colors: [
                          PBMCTheme.secondaryColor,
                          PBMCTheme.primaryColor,
                        ],
                      )
                    : null,
                color: isMe ? null : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16.r),
                border: !isMe ? Border.all(color: Colors.white24) : null,
              ),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.sp,
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Text(
                _formatTime(timestamp),
                style: TextStyle(color: Colors.white54, fontSize: 11.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
