import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/service/chat_api.dart';
import 'package:pbmc/service/gemini_service.dart';
import 'package:pbmc/model/chat_message.dart';
import 'package:pbmc/utils/theme_wrapper.dart';
import 'package:pbmc/widgets/chat_widgets.dart';

class ChatbotScreen extends StatelessWidget {
  final ChatApi api;

  const ChatbotScreen({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return PBMCChatbotScreen(chatApi: api);
  }
}

class PBMCChatbotScreen extends StatefulWidget {
  final ChatApi? chatApi;

  const PBMCChatbotScreen({super.key, this.chatApi});

  @override
  State<PBMCChatbotScreen> createState() => _PBMCChatbotScreenState();
}

class _PBMCChatbotScreenState extends State<PBMCChatbotScreen> {
  final List<ChatMessage> _messages = [
    ChatMessage.bot(
      "Salaam! I'm your PBMC AI assistant. I can help with postpartum recovery, mental health support, nutrition, caretaker hiring, therapy booking, marketplace orders, and more. How can I support you today?",
    ),
  ];

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  bool _isTyping = false;
  bool _hasText = false;

  late final GeminiService _gemini;

  @override
  void initState() {
    super.initState();
    _gemini = GeminiService();

    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() {
          _hasText = hasText;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _messages.add(ChatMessage.user(text));
      _controller.clear();
      _isSending = true;
      _isTyping = true;
      _hasText = false;
    });

    await Future.delayed(const Duration(milliseconds: 60));
    _scrollToBottom();

    try {
      final prompt = _gemini.createPBMCPrompt(text);
      final reply = await _gemini.generateContent(prompt);
      setState(() {
        _messages.add(ChatMessage.bot(reply));
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage.bot(
          "I'm having trouble reaching the AI service right now. " +
          "Please check your internet connection or try again later.",
        ));
      });
    } finally {
      setState(() {
        _isSending = false;
        _isTyping = false;
      });
      await Future.delayed(const Duration(milliseconds: 60));
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 100,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = PBMCThemeWrapper.of(context);

    return Scaffold(
      backgroundColor: theme.pageBg,
      appBar: AppBar(
        backgroundColor: theme.primary,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [theme.primary, theme.primaryDark],
                ),
              ),
              child: const Icon(Icons.support_agent_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PBMC AI Assistant',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: Colors.white)),
                Row(
                  children: [
                    OnlineDot(color: theme.accent),
                    const SizedBox(width: 6),
                    Text('Online  Gemini',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.9))),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Messages
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [theme.bgTop, theme.bgBottom],
                  ),
                ),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isTyping && index == _messages.length) {
                      return TypingBubble(theme: theme);
                    }
                    return MessageBubble(
                        message: _messages[index], theme: theme);
                  },
                ),
              ),
            ),

            // Input
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AutoGrowTextField(
                      controller: _controller,
                      hintText:
                          "Ask about recovery, therapy, nutrition, caretaker hiring, marketplace",
                      onSubmitted: () => _sendMessage(),
                      enabled: !_isSending,
                      theme: theme,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SendButton(
                    enabled: !_isSending && _hasText,
                    onPressed: _sendMessage,
                    theme: theme,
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
