import 'package:flutter/material.dart';
import 'package:pbmc/model/chat_models.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage m;
  const ChatBubble({super.key, required this.m});

  @override
  Widget build(BuildContext context) {
    final isUser = m.sender == Sender.user;
    final bg = isUser ? const Color(0xFF6F4FA3) : const Color(0xFFF6ECFF);
    final fg = isUser ? Colors.white : const Color(0xFF402B5A);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 640),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              blurRadius: 10,
              color: Colors.black.withOpacity(0.05),
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: DefaultTextStyle(
          style: TextStyle(color: fg, fontSize: 15, height: 1.35),
          child: isUser
              ? Text(m.text)
              : SelectableText(
                  m.text,
                  style: TextStyle(color: fg, fontSize: 15, height: 1.35),
                ),
        ),
      ),
    );
  }
}

class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});
  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = (int i) => FadeTransition(
          opacity: Tween(begin: 0.2, end: 1.0).animate(
            CurvedAnimation(
              parent: c,
              curve: Interval(0.2 * i, 0.6 + 0.2 * i, curve: Curves.easeInOut),
            ),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: CircleAvatar(radius: 3),
          ),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF6ECFF),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(children: [dot(0), dot(1), dot(2)]),
        ),
      ],
    );
  }
}

class SuggestionChips extends StatelessWidget {
  final void Function(String) onTap;
  const SuggestionChips({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final suggestions = <String>[
      'Baby blues vs PPD?',
      'Safe self-care ideas',
      'Help me sleep better',
      'Breastfeeding latch tips',
      'Find a therapist near me',
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: suggestions
          .map((t) => ActionChip(
                backgroundColor: const Color(0xFFF6ECFF),
                label: Text(t),
                onPressed: () => onTap(t),
                labelStyle: const TextStyle(color: Color(0xFF402B5A)),
                elevation: 0,
              ))
          .toList(),
    );
  }
}
