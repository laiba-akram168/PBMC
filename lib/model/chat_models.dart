import 'package:flutter/foundation.dart';

enum Sender { user, assistant }

@immutable
class ChatMessage {
  final String id;
  final String text;
  final Sender sender;
  final DateTime time;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.time,
  });

  factory ChatMessage.user(String text) => ChatMessage(
        id: UniqueKey().toString(),
        text: text,
        sender: Sender.user,
        time: DateTime.now(),
      );

  factory ChatMessage.assistant(String text) => ChatMessage(
        id: UniqueKey().toString(),
        text: text,
        sender: Sender.assistant,
        time: DateTime.now(),
      );
}
