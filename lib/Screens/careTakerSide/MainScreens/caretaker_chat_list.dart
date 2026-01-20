import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'caretaker_chat_screen.dart';

class CaretakerChatListScreen extends StatelessWidget {
  const CaretakerChatListScreen({Key? key}) : super(key: key);

  Future<String> _getMotherName(String motherUid) async {
    try {
      // First try to get from mothers collection
      final motherDoc = await FirebaseFirestore.instance
          .collection('mothers')
          .doc(motherUid)
          .get();
      if (motherDoc.exists) {
        final data = motherDoc.data();
        return data?['name'] ??
            data?['fullName'] ??
            data?['displayName'] ??
            'Mother';
      }
      // Fallback to users collection
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherUid)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['name'] ??
            data?['fullName'] ??
            data?['displayName'] ??
            'Mother';
      }
      return 'Mother';
    } catch (e) {
      return 'Mother';
    }
  }

  @override
  Widget build(BuildContext context) {
    final caretakerUid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      backgroundColor: PBMCTheme.caretakerLight,
      appBar: AppBar(
        title: Text(
          'Chats',
          style: TextStyle(
            color: PBMCTheme.caretakerTextPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: PBMCTheme.caretakerLight,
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
            return Center(
              child: Text(
                'Error: \n${snapshot.error}',
                style: TextStyle(color: Colors.red),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No chats yet',
                style: TextStyle(
                  color: PBMCTheme.caretakerTextSecondary,
                  fontSize: 16,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: docs.length,
            itemBuilder: (context, idx) {
              final chat = docs[idx].data() as Map<String, dynamic>;
              final chatId = docs[idx].id;
              final motherUid = chat['motherUid'] ?? '';
              final motherName = chat['motherName'] ?? '';
              final lastMessage = chat['lastMessage'] ?? '';
              final lastTimestamp = (chat['lastTimestamp'] as Timestamp?)
                  ?.toDate();

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                elevation: 1,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: FutureBuilder<String>(
                  future: motherName.isNotEmpty
                      ? Future.value(motherName)
                      : _getMotherName(motherUid),
                  builder: (context, nameSnapshot) {
                    final displayName = nameSnapshot.data ?? 'Mother';
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: PBMCTheme.caretakerPrimary.withOpacity(
                          0.1,
                        ),
                        child: Icon(
                          Icons.person,
                          color: PBMCTheme.caretakerPrimary,
                        ),
                      ),
                      title: Text(
                        displayName,
                        style: TextStyle(
                          color: PBMCTheme.caretakerTextPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: PBMCTheme.caretakerTextSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      trailing: lastTimestamp != null
                          ? Text(
                              '${lastTimestamp.hour}:${lastTimestamp.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: PBMCTheme.caretakerTextSecondary,
                                fontSize: 12,
                              ),
                            )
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
                ),
              );
            },
          );
        },
      ),
    );
  }
}
