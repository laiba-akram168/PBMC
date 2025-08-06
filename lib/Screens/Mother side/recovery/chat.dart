import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class MotherDoctorChatScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final String motherId;
  final String motherName;

  const MotherDoctorChatScreen({
    Key? key,
    required this.doctorId,
    required this.doctorName,
    required this.motherId,
    required this.motherName,
  }) : super(key: key);

  @override
  State<MotherDoctorChatScreen> createState() => _MotherDoctorChatScreenState();
}

class _MotherDoctorChatScreenState extends State<MotherDoctorChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final DatabaseReference database = FirebaseDatabase.instance.ref();

  late String conversationId;

  @override
  void initState() {
    super.initState();
    conversationId = _getConversationId(widget.motherId, widget.doctorId);
  }

  String _getConversationId(String id1, String id2) {
    return id1.compareTo(id2) < 0 ? '${id1}_$id2' : '${id2}_$id1';
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final msg = {
      'senderId': widget.motherId,
      'senderName': widget.motherName,
      'message': text,
      'timestamp': ServerValue.timestamp,
      'type': 'text',
    };

    database.child('chats/$conversationId').push().set(msg);
    _messageController.clear();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatRef = database.child('chats/$conversationId');

    return Scaffold(
      appBar: AppBar(
        title: Text('Chat with ${widget.doctorName}'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: chatRef.orderByChild('timestamp').onValue,
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  final data = snapshot.data!.snapshot.value;
                  if (data is Map) {
                    final messages = data.entries
                        .map((entry) => Map<String, dynamic>.from(entry.value))
                        .toList()
                      ..sort((a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int));

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg['senderId'] == widget.motherId;
                        final time = DateTime.fromMillisecondsSinceEpoch(msg['timestamp']);
                        final timeString = DateFormat('hh:mm a').format(time);

                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 280),
                            decoration: BoxDecoration(
                              color: isMe ? Colors.deepPurple : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg['message'],
                                  style: TextStyle(
                                    color: isMe ? Colors.white : Colors.black,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeString,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }
                }
                return const Center(child: Text("No messages yet"));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _sendMessage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(12),
                  ),
                  child: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
