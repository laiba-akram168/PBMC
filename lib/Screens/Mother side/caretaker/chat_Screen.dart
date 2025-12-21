import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../constants/pbmc_theme.dart';


class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> caretaker;

  const ChatScreen({super.key, required this.caretaker});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {
      'text': 'Hello, I need help with my newborn',
      'sender': 'mother',
      'time': '10:30 AM',
    },
    {
      'text': 'Hello! I can help with newborn care',
      'sender': 'caretaker',
      'time': '10:32 AM',
    },
    {
      'text': 'I have 5 years experience with infants',
      'sender': 'caretaker',
      'time': '10:33 AM',
      'isVoiceNote': false,
    },
  ];
  bool _isRecording = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Row(
        children: [
          CircleAvatar(
            radius: 18.r,
            backgroundImage: AssetImage(widget.caretaker['image']),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.caretaker['name'],
                  style: TextStyle(fontSize: 16.sp),
                ),
                Text(
                  widget.caretaker['online'] ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: widget.caretaker['online']
                        ? PBMCTheme.onlineColor
                        : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: PBMCTheme.primaryColor,
      actions: [
        IconButton(
          icon: const Icon(Icons.call),
          onPressed: () {
            // Implement call functionality
          },
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      padding: EdgeInsets.all(16.r),
      reverse: true,
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isMe = message['sender'] == 'mother';
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 16.r,
              backgroundImage: AssetImage(widget.caretaker['image']),
            ),
          SizedBox(width: 8.w),
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 12.h,
              ),
              decoration: BoxDecoration(
                color: isMe
                    ? PBMCTheme.secondaryColor
                    : PBMCTheme.primaryColor,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message['isVoiceNote'] ?? false)
                    _buildVoiceNotePlayer(isMe),
                  if (!(message['isVoiceNote'] ?? false))
                    Text(
                      message['text'],
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.white70,
                        fontSize: 14.sp,
                      ),
                    ),
                  SizedBox(height: 4.h),
                  Text(
                    message['time'],
                    style: TextStyle(
                      color: isMe
                          ? Colors.white.withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.5),
                      fontSize: 10.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) SizedBox(width: 8.w),
        ],
      ),
    );
  }

  Widget _buildVoiceNotePlayer(bool isMe) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.play_arrow, color: Colors.white),
          onPressed: () {
            // Play voice note
          },
        ),
        Expanded(
          child: Slider(
            value: 0.3,
            onChanged: (value) {},
            activeColor: Colors.white,
            inactiveColor: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        Text(
          '1:25',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildMessageInput() {
    return Padding(
      padding: EdgeInsets.all(16.r),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _isRecording ? Icons.stop : Icons.mic,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isRecording = !_isRecording;
              });
            },
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5), fontSize: 14.sp),
                filled: true,
                fillColor: PBMCTheme.primaryColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 12.h,
                ),
              ),
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.white),
            onPressed: () {
              if (_messageController.text.isNotEmpty) {
                setState(() {
                  _messages.insert(
                    0,
                    {
                      'text': _messageController.text,
                      'sender': 'mother',
                      'time': TimeOfDay.now().format(context),
                      'isVoiceNote': false,
                    },
                  );
                  _messageController.clear();
                });
              }
            },
          ),
        ],
      ),
    );
  }
}
