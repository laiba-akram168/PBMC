class ChatMessage {
  final String fromRole; // 'user' or 'bot'
  final String text;
  final DateTime ts;
  final String? intent;
  final double? confidence;
  final bool? riskFlag;

  ChatMessage({
    required this.fromRole,
    required this.text,
    required this.ts,
    this.intent,
    this.confidence,
    this.riskFlag,
  });

  factory ChatMessage.fromHistoryJson(Map<String, dynamic> j) => ChatMessage(
        fromRole: j['from_role'] ?? 'bot',
        text: j['text'] ?? '',
        ts: DateTime.fromMillisecondsSinceEpoch(((j['ts'] ?? 0.0) * 1000).round()),
        intent: j['intent'],
        confidence: (j['confidence'] == null) ? null : (j['confidence'] as num).toDouble(),
        riskFlag: j['risk_flag'],
      );
}

class ChatReply {
  final String reply;
  final String intent;
  final double confidence;
  final bool riskFlag;
  final List<String> suggestedActions;

  ChatReply({
    required this.reply,
    required this.intent,
    required this.confidence,
    required this.riskFlag,
    required this.suggestedActions,
  });

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
        reply: j['reply'] ?? '',
        intent: j['intent'] ?? 'supportive_default',
        confidence: (j['confidence'] as num).toDouble(),
        riskFlag: j['risk_flag'] ?? false,
        suggestedActions: (j['suggested_actions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            <String>[],
      );
}

class ExerciseItem {
  final String id;
  final String name;
  final String howTo;
  final String safety;
  final int durationMin;

  ExerciseItem({required this.id, required this.name, required this.howTo, required this.safety, required this.durationMin});

  factory ExerciseItem.fromJson(Map<String, dynamic> j) => ExerciseItem(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        howTo: j['how_to'] ?? '',
        safety: j['safety'] ?? '',
        durationMin: (j['duration_min'] ?? 0) as int,
      );
}
