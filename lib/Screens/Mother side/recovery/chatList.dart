import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'chat.dart';

class MotherChatListScreen extends StatefulWidget {
  final String motherId;
  final String motherName;

  const MotherChatListScreen({
    Key? key,
    required this.motherId,
    required this.motherName,
  }) : super(key: key);

  @override
  State<MotherChatListScreen> createState() => _MotherChatListScreenState();
}

class _MotherChatListScreenState extends State<MotherChatListScreen> {
  final DatabaseReference db = FirebaseDatabase.instance.ref();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Chats'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: db.child('chats').onValue,
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: Text('No conversations yet.'));
          }

          final data = snapshot.data!.snapshot.value as Map;
          final motherChats = data.entries.where((entry) {
            final chatId = entry.key.toString();
            return chatId.contains(widget.motherId);
          });

          if (motherChats.isEmpty) {
            return const Center(child: Text('No conversations found.'));
          }

          final chatList = motherChats.map((chat) {
            final chatId = chat.key;
            final messagesMap = Map<String, dynamic>.from(chat.value);
            final messages = messagesMap.values.map((e) => Map<String, dynamic>.from(e)).toList()
              ..sort((a, b) => (b['timestamp'] as int).compareTo(a['timestamp'] as int));
            final lastMessage = messages.first;

            final ids = chatId.split('_');
            final doctorId = ids.firstWhere((id) => id != widget.motherId);
            final doctorName = lastMessage['senderId'] == doctorId
                ? lastMessage['senderName'] ?? 'Doctor'
                : 'Doctor';

            return {
              'chatId': chatId,
              'doctorId': doctorId,
              'doctorName': doctorName,
              'lastMessage': lastMessage['message'] ?? '',
              'timestamp': lastMessage['timestamp'] ?? 0,
            };
          }).toList()
            ..sort((a, b) => (b['timestamp'] as int).compareTo(a['timestamp'] as int));

          return ListView.separated(
            itemCount: chatList.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) {
              final chat = chatList[index];
              final time = DateTime.fromMillisecondsSinceEpoch(chat['timestamp']);
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(chat['doctorName']),
                subtitle: Text(chat['lastMessage'], maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  '${time.hour}:${time.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MotherDoctorChatScreen(
                        doctorId: chat['doctorId'],
                        doctorName: chat['doctorName'],
                        motherId: widget.motherId,
                        motherName: widget.motherName,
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
