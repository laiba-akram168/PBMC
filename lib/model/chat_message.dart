class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // Factory constructor for user messages
  factory ChatMessage.user(String text) {
    return ChatMessage(
      text: text,
      isUser: true,
    );
  }

  // Factory constructor for bot messages
  factory ChatMessage.bot(String text) {
    return ChatMessage(
      text: text,
      isUser: false,
    );
  }

  @override
  String toString() {
    return 'ChatMessage(text: $text, isUser: $isUser, timestamp: $timestamp)';
  }
}
