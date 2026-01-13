import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'caretaker_audio_call_screen.dart';

class CaretakerChatScreen extends StatefulWidget {
  final String chatId;
  final String motherUid;
  const CaretakerChatScreen({Key? key, required this.chatId, required this.motherUid}) : super(key: key);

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
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).set({
      'caretakerUid': _caretakerUid,
      'motherUid': widget.motherUid,
      'lastMessage': text,
      'lastTimestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    _msgController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.caretakerLight,
      appBar: AppBar(
        title: Text(
          _motherName,
          style: TextStyle(
            color: PBMCTheme.caretakerTextPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: PBMCTheme.caretakerCardLight,
        iconTheme: IconThemeData(color: PBMCTheme.caretakerPrimary),
        elevation: 0,
        actions: [
          // Audio call button
          IconButton(
            icon: Icon(
              Icons.call,
              color: PBMCTheme.caretakerPrimary,
            ),
            tooltip: 'Audio Call',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CaretakerAudioCallScreen(
                    motherUid: widget.motherUid,
                    motherName: _motherName,
                    chatId: widget.chatId,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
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
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, idx) {
                    final msg = docs[idx].data() as Map<String, dynamic>;
                    final isMe = msg['senderUid'] == _caretakerUid;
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
