import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';

class CaretakerChatScreen extends StatefulWidget {
  final String chatId;
  final String motherUid;
  const CaretakerChatScreen({
    Key? key,
    required this.chatId,
    required this.motherUid,
  }) : super(key: key);

  @override
  State<CaretakerChatScreen> createState() => _CaretakerChatScreenState();
}

class _CaretakerChatScreenState extends State<CaretakerChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  late String _caretakerUid;
  String _motherName = 'Mother';

  @override
  void initState() {
    super.initState();
    _caretakerUid = FirebaseAuth.instance.currentUser!.uid;
    _loadMotherInfo();
  }

  Future<void> _loadMotherInfo() async {
    try {
      final chatDoc = await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .get();
      if (chatDoc.exists) {
        setState(() {
          _motherName = chatDoc.data()?['motherName'] ?? 'Mother';
        });
      }
    } catch (e) {
      print('Error loading mother info: $e');
    }
  }

  void _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    final msgData = {
      'senderUid': _caretakerUid,
      'receiverUid': widget.motherUid,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    };
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add(msgData);
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .set({
          'caretakerUid': _caretakerUid,
          'motherUid': widget.motherUid,
          'lastMessage': text,
          'lastTimestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
    _msgController.clear();
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final date = timestamp.toDate();
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: PBMCTheme.caretakerPrimary.withOpacity(0.1),
              child: Icon(
                Icons.person,
                size: 20,
                color: PBMCTheme.caretakerPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _motherName,
                  style: TextStyle(
                    color: PBMCTheme.caretakerTextPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Online',
                  style: TextStyle(
                    color: PBMCTheme.caretakerPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: PBMCTheme.caretakerPrimary),
        elevation: 0.5,
        actions: [
          // Audio call button
          ZegoSendCallInvitationButton(
            isVideoCall: false,
            invitees: [ZegoUIKitUser(id: widget.motherUid, name: _motherName)],
            iconSize: const Size(40, 40),
            buttonSize: const Size(50, 50),
            icon: ButtonIcon(
              icon: Icon(Icons.call, color: PBMCTheme.caretakerPrimary),
            ),
            onPressed: (code, message, List<String> errorInvitees) {
              if (code.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Call failed: $message')),
                );
              }
            },
          ),
          // Video call button
          ZegoSendCallInvitationButton(
            isVideoCall: true,
            invitees: [ZegoUIKitUser(id: widget.motherUid, name: _motherName)],
            iconSize: const Size(40, 40),
            buttonSize: const Size(50, 50),
            icon: ButtonIcon(
              icon: Icon(Icons.videocam, color: PBMCTheme.caretakerPrimary),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          color: PBMCTheme.caretakerLight.withOpacity(0.5),
        ),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(widget.chatId)
                    .collection('messages')
                    .orderBy('timestamp')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: PBMCTheme.caretakerPrimary,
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
                            size: 64,
                            color: PBMCTheme.caretakerPrimary.withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: TextStyle(
                              color: PBMCTheme.caretakerTextSecondary,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start a conversation!',
                            style: TextStyle(
                              color: PBMCTheme.caretakerTextSecondary
                                  .withOpacity(0.7),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, idx) {
                      // Reverse the index since we're using reverse: true
                      final reversedIdx = docs.length - 1 - idx;
                      final msg =
                          docs[reversedIdx].data() as Map<String, dynamic>;
                      final isMe = msg['senderUid'] == _caretakerUid;
                      final timestamp = msg['timestamp'] as Timestamp?;
                      final timeStr = _formatTime(timestamp);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: isMe
                              ? MainAxisAlignment.end
                              : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (!isMe) ...[
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: PBMCTheme.caretakerPrimary
                                    .withOpacity(0.1),
                                child: Icon(
                                  Icons.person,
                                  size: 16,
                                  color: PBMCTheme.caretakerPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.7,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? PBMCTheme.caretakerPrimary
                                      : Colors.white,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(18),
                                    topRight: const Radius.circular(18),
                                    bottomLeft: Radius.circular(isMe ? 18 : 4),
                                    bottomRight: Radius.circular(isMe ? 4 : 18),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 5,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      msg['text'] ?? '',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: isMe
                                            ? Colors.white
                                            : PBMCTheme.caretakerTextPrimary,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      timeStr,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isMe
                                            ? Colors.white.withOpacity(0.7)
                                            : PBMCTheme.caretakerTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (isMe) const SizedBox(width: 8),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            // Message Input Area
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: PBMCTheme.caretakerLight.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          controller: _msgController,
                          textCapitalization: TextCapitalization.sentences,
                          maxLines: null,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: TextStyle(
                              color: PBMCTheme.caretakerTextSecondary,
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: PBMCTheme.caretakerPrimary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 22,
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
}
