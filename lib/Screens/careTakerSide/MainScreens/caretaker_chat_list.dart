import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'caretaker_chat_screen.dart';

class CaretakerChatListScreen extends StatelessWidget {
  const CaretakerChatListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
  final caretakerUid = FirebaseAuth.instance.currentUser!.uid;
  print('Caretaker UID: ' + caretakerUid); // Debug print
    return Scaffold(
      backgroundColor: PBMCTheme.caretakerLight,
      appBar: AppBar(
        title: Text('Chats', style: TextStyle(color: PBMCTheme.caretakerTextPrimary)),
        backgroundColor: PBMCTheme.caretakerCardLight,
        iconTheme: IconThemeData(color: PBMCTheme.caretakerPrimary),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: caretakerUid)
            .orderBy('lastTimestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: \\n${snapshot.error}', style: TextStyle(color: Colors.red)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No chats yet'));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, idx) {
              final chat = docs[idx].data() as Map<String, dynamic>;
              final chatId = docs[idx].id;
              final motherUid = chat['motherUid'] ?? '';
              final lastMessage = chat['lastMessage'] ?? '';
              final lastTimestamp = (chat['lastTimestamp'] as Timestamp?)?.toDate();
              return ListTile(
                leading: const Icon(Icons.person),
                title: Text('Mother: $motherUid'),
                subtitle: Text(lastMessage),
                trailing: lastTimestamp != null
                    ? Text('${lastTimestamp.hour}:${lastTimestamp.minute.toString().padLeft(2, '0')}')
                    : null,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CaretakerChatScreen(
                        chatId: chatId,
                        motherUid: motherUid,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
