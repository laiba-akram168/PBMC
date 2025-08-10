import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../constants/pbmc_theme.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'bot',
      'text': 'Hi! I\'m your postpartum support bot. How can I help you today?',
      'animation': null,
    },
  ];
  final FocusNode _focusNode = FocusNode();
  bool _isKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupKeyboardListener();
  }

  void _initializeAnimations() {
    for (var msg in _messages) {
      if (msg['role'] == 'bot') {
        msg['animation'] = AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 300),
        )..forward();
      }
    }
  }

  void _setupKeyboardListener() {
    _focusNode.addListener(() {
      final newValue = _focusNode.hasFocus;
      if (newValue != _isKeyboardVisible) {
        setState(() {
          _isKeyboardVisible = newValue;
        });
      }
    });
  }

  void _sendMessage() {
    String question = _controller.text.trim();
    if (question.isEmpty) return;

    setState(() {
      _messages.add({
        'role': 'user',
        'text': question,
        'animation': null,
      });
      _controller.clear();
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      final botReply = _generateReply(question);
      final animationController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );

      setState(() {
        _messages.add({
          'role': 'bot',
          'text': botReply,
          'animation': animationController,
        });
      });

      SchedulerBinding.instance.addPostFrameCallback((_) {
        animationController.forward();
      });
    });
  }

  String _generateReply(String question) {
    question = question.toLowerCase();
    if (question.contains('symptom')) {
      return 'Common symptoms include persistent sadness, anxiety, irritability, fatigue, and feelings of hopelessness.';
    } else if (question.contains('help') || question.contains('treatment')) {
      return 'Effective treatments include:\n\n• Cognitive Behavioral Therapy\n• Support groups\n• Medication\n• Self-care strategies';
    } else if (question.contains('normal')) {
      return 'Baby blues are common for up to 2 weeks. Persistent or severe symptoms might indicate postpartum depression.';
    } else if (question.contains('sleep')) {
      return 'Sleep deprivation can worsen your mood. Try to rest when the baby sleeps and ask loved ones for help.';
    } else if (question.contains('emergency') || question.contains('urgent')) {
      return 'Please contact emergency services immediately or your doctor if you feel unsafe. You are not alone.';
    }
    return 'That’s a great question. Can you share more about what you are experiencing? I’m here to help.';
  }

  Widget _buildChatBubble(Map<String, dynamic> message, BuildContext context) {
    final isUser = message['role'] == 'user';
    final animation = message['animation'] as AnimationController?;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: FadeTransition(
        opacity: animation?.drive(CurveTween(curve: Curves.easeIn)) ?? const AlwaysStoppedAnimation(1.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isUser)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6F5792),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.face, color: Colors.white, size: 18),
                ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF6F5792) : Colors.grey[100],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                  ),
                  child: Text(
                    message['text'],
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.grey[800],
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (isUser)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF452B53),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Postpartum Support Chat',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Color(0xFF6F5792)),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('About This Chat'),
                  content: const Text(
                    'This chatbot provides general information about postpartum mental health. '
                        'It is not a substitute for professional medical advice. In case of emergency, contact your doctor.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: PBMCTheme.buildBackground(
        child:Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildChatBubble(msg, context);
              },
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(
              bottom: _isKeyboardVisible
                  ? MediaQuery.of(context).viewInsets.bottom
                  : 16,
              left: 16,
              right: 16,
              top: 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                        border: InputBorder.none,
                        hintStyle: TextStyle(color: Colors.grey),
                      ),
                      maxLines: 3,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF6F5792),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
    );
  }

  @override
  void dispose() {
    for (var msg in _messages) {
      if (msg['animation'] != null) {
        (msg['animation'] as AnimationController).dispose();
      }
    }
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}
