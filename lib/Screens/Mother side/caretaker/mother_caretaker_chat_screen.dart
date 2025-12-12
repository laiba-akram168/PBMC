import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MotherCaretakerChatScreen extends StatefulWidget {
  final String caretakerUid;
  final String caretakerName;
  const MotherCaretakerChatScreen({Key? key, required this.caretakerUid, required this.caretakerName}) : super(key: key);

  @override
  State<MotherCaretakerChatScreen> createState() => _MotherCaretakerChatScreenState();
}

class _MotherCaretakerChatScreenState extends State<MotherCaretakerChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  late String _motherUid;
  late String _chatId;

  @override
  void initState() {
    super.initState();
    _motherUid = FirebaseAuth.instance.currentUser!.uid;
    _chatId = _generateChatId(_motherUid, widget.caretakerUid);
  }

  String _generateChatId(String motherUid, String caretakerUid) {
    // Always order UIDs to avoid duplicate chats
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat with ${widget.caretakerName}', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF6F5792),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(_chatId)
                  .collection('messages')
                  .orderBy('timestamp')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, idx) {
                    final msg = docs[idx].data() as Map<String, dynamic>;
                    final isMe = msg['senderUid'] == _motherUid;
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.purple[200] : Colors.grey[300],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(msg['text'] ?? '', style: const TextStyle(fontSize: 16)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    decoration: const InputDecoration(hintText: 'Type a message...'),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
