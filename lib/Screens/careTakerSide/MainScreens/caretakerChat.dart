import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class ChatScreen extends StatelessWidget {
  final List<Map<String, dynamic>> messages = [
    {
      "text": "Hello, I need help with my newborn",
      "sender": "mother",
      "time": "10:30 AM"
    },
    {
      "text": "Hello! I can help with newborn care",
      "sender": "caretaker",
      "time": "10:32 AM"
    },
    {
      "text": "I have 5 years experience with infants",
      "sender": "caretaker",
      "time": "10:33 AM"
    },
    {
      "text": "That's great! My baby has some sleeping issues.",
      "sender": "mother",
      "time": "10:35 AM"
    },
    {
      "text": "I can guide you through some tips to improve your baby's sleep.",
      "sender": "caretaker",
      "time": "10:36 AM"
    },
  ];

  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color headerColor = PBMCTheme.caretakerPrimary;
  final Color senderColor = PBMCTheme.caretakerPrimary;
  final Color receiverColor = PBMCTheme.caretakerCardLight;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top AppBar with Back Arrow
            Container(
              padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              width: double.infinity,
              color: headerColor,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  Center(
                    child: Text(
                      'Chat with Caretaker',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Messages
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isSender = message['sender'] == 'caretaker';
                  return Align(
                    alignment:
                        isSender ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: EdgeInsets.symmetric(vertical: 6),
                      padding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: 270),
                      decoration: BoxDecoration(
                        color: isSender ? senderColor : receiverColor,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                          bottomLeft: Radius.circular(isSender ? 16 : 0),
                          bottomRight: Radius.circular(isSender ? 0 : 16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: isSender
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          Text(
                            message['text'],
                            style: TextStyle(
                              color: isSender ? Colors.white : Colors.black87,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            message['time'],
                            style: TextStyle(
                              fontSize: 11,
                              color: isSender ? Colors.white70 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Message Input Area
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.image, color: headerColor),
                  ),
                  SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: headerColor,
                    child: Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
