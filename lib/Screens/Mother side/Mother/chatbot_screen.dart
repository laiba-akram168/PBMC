import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/constants/api_constants.dart';

class PpdChatScreen extends StatefulWidget {
  const PpdChatScreen({super.key});

  @override
  State<PpdChatScreen> createState() => _PpdChatScreenState();
}

class _PpdChatScreenState extends State<PpdChatScreen>
    with SingleTickerProviderStateMixin {
  bool _isTyping = false;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Chat history for context
  final List<Map<String, String>> _chatHistory = [];

  // System prompt for PPD support
  static const String _systemPrompt = '''You are a compassionate mental health support assistant specializing in Postpartum Depression (PPD).
Your role is to provide empathetic, supportive, and evidence-based guidance to new mothers.
Always be kind, understanding, and non-judgmental. Offer coping strategies, emotional support, and helpful resources.
If someone expresses thoughts of self-harm or severe crisis, immediately encourage them to contact emergency services or crisis hotlines like:
- National Suicide Prevention Lifeline: 988
- Crisis Text Line: Text HOME to 741741
- Postpartum Support International: 1-800-944-4773
Keep responses concise (2-3 paragraphs max), warm, and supportive. Use emojis occasionally to convey warmth.''';

  List<Map<String, dynamic>> _messages = [
    {
      'text':
          "Hello 🌸 I'm here to support you through Postpartum Depression (PPD). Share your feelings openly, and I'll provide compassionate guidance and coping strategies.",
      'isBot': true,
      'timestamp': DateTime.now(),
    },
  ];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<String> _sendToGroq(String userMessage) async {
    // Add user message to history
    _chatHistory.add({'role': 'user', 'content': userMessage});

    // Build messages array with system prompt and chat history
    final messages = [
      {'role': 'system', 'content': _systemPrompt},
      ..._chatHistory,
    ];

    try {
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer ${ApiConstants.groqApiKey}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-8b-instant', // Fast and free model
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 1024,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final assistantMessage = data['choices'][0]['message']['content'] as String;

        // Add assistant response to history
        _chatHistory.add({'role': 'assistant', 'content': assistantMessage});

        // Keep history manageable (last 20 messages)
        if (_chatHistory.length > 20) {
          _chatHistory.removeRange(0, _chatHistory.length - 20);
        }

        return assistantMessage;
      } else {
        debugPrint('Groq API Error: ${response.statusCode} - ${response.body}');
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error calling Groq API: $e');
      rethrow;
    }
  }

  void _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({
        'text': text,
        'isBot': false,
        'timestamp': DateTime.now(),
      });
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    try {
      debugPrint('📤 Sending to Groq: $text');
      final botResponse = await _sendToGroq(text);
      debugPrint('📥 Groq response received');

      if (mounted) {
        setState(() {
          _messages.add({
            'text': botResponse,
            'isBot': true,
            'timestamp': DateTime.now(),
          });
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Groq API Error: $e');
      debugPrint('Stack trace: $stackTrace');

      // Provide helpful fallback response based on user message
      String fallbackResponse = _getFallbackResponse(text);

      if (mounted) {
        setState(() {
          _messages.add({
            'text': fallbackResponse,
            'isBot': true,
            'timestamp': DateTime.now(),
          });
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  String _getFallbackResponse(String userMessage) {
    final lowerMessage = userMessage.toLowerCase();

    // Crisis keywords
    if (lowerMessage.contains('suicide') ||
        lowerMessage.contains('kill myself') ||
        lowerMessage.contains('end it all') ||
        lowerMessage.contains('want to die')) {
      return "I'm very concerned about what you're sharing. Please reach out for immediate help:\n\n"
          "🆘 National Suicide Prevention Lifeline: 988\n"
          "🆘 Crisis Text Line: Text HOME to 741741\n\n"
          "You are not alone, and help is available 24/7. Please contact emergency services if you're in immediate danger. 💜";
    }

    // Feeling low/depressed
    if (lowerMessage.contains('low') ||
        lowerMessage.contains('depressed') ||
        lowerMessage.contains('sad') ||
        lowerMessage.contains('hopeless')) {
      return "I hear you, and I'm so sorry you're feeling this way. 💜 What you're experiencing is valid, and many mothers go through this.\n\n"
          "Here are some things that might help:\n"
          "• Reach out to someone you trust\n"
          "• Try to rest when possible\n"
          "• Remember: This is temporary, and you're doing better than you think\n\n"
          "Would you like to talk more about what you're feeling?";
    }

    // Anxiety/overwhelmed
    if (lowerMessage.contains('anxious') ||
        lowerMessage.contains('anxiety') ||
        lowerMessage.contains('overwhelm') ||
        lowerMessage.contains('stressed')) {
      return "Feeling overwhelmed is so common with PPD. You're not alone in this. 🌸\n\n"
          "Try these grounding techniques:\n"
          "• Take 3 deep breaths: In for 4, hold for 4, out for 6\n"
          "• Name 5 things you can see, 4 you can touch, 3 you can hear\n"
          "• It's okay to ask for help - you don't have to do this alone\n\n"
          "What feels most overwhelming right now?";
    }

    // Sleep issues
    if (lowerMessage.contains('sleep') ||
        lowerMessage.contains('tired') ||
        lowerMessage.contains('exhausted')) {
      return "Sleep deprivation is incredibly hard, especially with PPD. 😔\n\n"
          "Some suggestions:\n"
          "• Accept help from family/friends for night duties\n"
          "• Try to nap when baby sleeps\n"
          "• Create a calming bedtime routine\n"
          "• Talk to your doctor if insomnia persists\n\n"
          "Remember: Your well-being matters just as much as your baby's. 💜";
    }

    // Bonding issues
    if (lowerMessage.contains('bond') ||
        lowerMessage.contains('connect') ||
        lowerMessage.contains('love my baby')) {
      return "Many mothers worry about bonding, and it's more common than you think. 💕\n\n"
          "Bonding takes time, and PPD can make it harder. This doesn't make you a bad mother!\n\n"
          "Tips to help:\n"
          "• Skin-to-skin contact\n"
          "• Talk or sing to your baby\n"
          "• Focus on small moments of connection\n"
          "• Be patient with yourself - bonding can develop gradually\n\n"
          "Your feelings are valid, and this will get better. 🌸";
    }

    // General support/greeting
    if (lowerMessage.contains('help') ||
        lowerMessage.contains('hello') ||
        lowerMessage.contains('hi') ||
        lowerMessage.length < 20) {
      return "Thank you for reaching out. I'm here to support you through PPD. 🌸\n\n"
          "You can talk to me about:\n"
          "• How you're feeling emotionally\n"
          "• Coping strategies\n"
          "• Sleep and self-care\n"
          "• Bonding concerns\n"
          "• When to seek professional help\n\n"
          "What's on your mind today?";
    }

    // Default supportive response
    return "Thank you for sharing with me. I want you to know that what you're feeling is valid, and you're not alone. 💜\n\n"
        "Many mothers experience PPD, and it's important to be gentle with yourself. Would you like to talk more about what you're experiencing?\n\n"
        "I'm here to listen and support you. If you need professional help, please don't hesitate to reach out to your healthcare provider.";
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showEmergencyHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            gradient: PBMCTheme.cardGradient,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: PBMCTheme.primaryLight.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: PBMCTheme.primaryColor.withValues(alpha: 0.4),
                blurRadius: 30,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70.w,
                  height: 70.w,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        PBMCTheme.errorColor.withValues(alpha: 0.2),
                        PBMCTheme.errorColor.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emergency_rounded,
                    size: 35.sp,
                    color: PBMCTheme.errorColor,
                  ),
                ),
                SizedBox(height: 20.h),
                Text(
                  'Emergency Support',
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  'If you are in crisis or having thoughts of harming yourself, please reach out immediately:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: PBMCTheme.textSecondary,
                    fontSize: 14.sp,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 24.h),
                _buildEmergencyOption(
                  'National Suicide Prevention Lifeline',
                  '988',
                  Icons.phone_rounded,
                  PBMCTheme.errorColor,
                ),
                SizedBox(height: 12.h),
                _buildEmergencyOption(
                  'Postpartum Support International',
                  '1-800-944-4773',
                  Icons.phone_in_talk_rounded,
                  PBMCTheme.primaryColor,
                ),
                SizedBox(height: 12.h),
                _buildEmergencyOption(
                  'Crisis Text Line',
                  'Text HOME to 741741',
                  Icons.message_rounded,
                  PBMCTheme.successColor,
                ),
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      foregroundColor: PBMCTheme.textPrimary,
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmergencyOption(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.05)],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        leading: Container(
          padding: EdgeInsets.all(10.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.3),
                color.withValues(alpha: 0.1),
              ],
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 22.sp, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: PBMCTheme.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 13.sp,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16.sp,
          color: color,
        ),
        onTap: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Mother Side Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: PBMCTheme.motherSideGradient,
            ),
          ),
          // Content
          SizedBox.expand(
            child: Column(
              children: [
                // Custom App Bar with Animation
                SafeArea(
                  bottom: false,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, -1),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _animationController,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                      child: Container(
                        margin: EdgeInsets.all(16.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 14.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              PBMCTheme.motherPrimary,
                              PBMCTheme.motherSecondary,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: PBMCTheme.motherPrimary.withOpacity(0.3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: PBMCTheme.motherPrimary.withOpacity(0.2),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: EdgeInsets.all(10.w),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      PBMCTheme.motherPrimary.withOpacity(0.2),
                                      PBMCTheme.motherSecondary.withOpacity(
                                        0.1,
                                      ),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 18.sp,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Container(
                              padding: EdgeInsets.all(10.w),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    PBMCTheme.motherPrimary,
                                    PBMCTheme.motherSecondary,
                                  ],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: PBMCTheme.primaryColor.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.psychology_rounded,
                                color: Colors.white,
                                size: 22.sp,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "PPD Support Chat",
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Row(
                                    children: [
                                      Container(
                                        width: 8.w,
                                        height: 8.w,
                                        decoration: BoxDecoration(
                                          color: PBMCTheme.successColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: PBMCTheme.successColor
                                                  .withValues(alpha: 0.5),
                                              blurRadius: 4,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: 6.w),
                                      Text(
                                        "Online & Ready to Help",
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _showEmergencyHelp(context),
                              child: Container(
                                padding: EdgeInsets.all(10.w),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      PBMCTheme.errorColor.withValues(
                                        alpha: 0.2,
                                      ),
                                      PBMCTheme.errorColor.withValues(
                                        alpha: 0.1,
                                      ),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.emergency_rounded,
                                  size: 20.sp,
                                  color: PBMCTheme.errorColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Messages + typing + input
                Expanded(
                  child: Column(
                    children: [
                      // Messages
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            16.w,
                            16.h,
                            16.w,
                            16.h + 72.h,
                          ),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final msg = _messages[index];
                            final isBot = msg['isBot'] as bool;
                            final timestamp = msg['timestamp'] as DateTime?;

                            return TweenAnimationBuilder<double>(
                              duration: Duration(
                                milliseconds: 400 + (index * 50),
                              ),
                              tween: Tween(begin: 0.0, end: 1.0),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Transform.translate(
                                  offset: Offset(
                                    isBot
                                        ? -30 * (1 - value)
                                        : 30 * (1 - value),
                                    0,
                                  ),
                                  child: Opacity(opacity: value, child: child),
                                );
                              },
                              child: Align(
                                alignment: isBot
                                    ? Alignment.centerLeft
                                    : Alignment.centerRight,
                                child: Column(
                                  crossAxisAlignment: isBot
                                      ? CrossAxisAlignment.start
                                      : CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      margin: EdgeInsets.symmetric(
                                        vertical: 6.h,
                                      ),
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.of(context).size.width *
                                            0.75,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16.w,
                                        vertical: 12.h,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: isBot
                                            ? PBMCTheme.cardGradient
                                            : PBMCTheme.primaryGradient,
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(20.r),
                                          topRight: Radius.circular(20.r),
                                          bottomLeft: Radius.circular(
                                            isBot ? 4.r : 20.r,
                                          ),
                                          bottomRight: Radius.circular(
                                            isBot ? 20.r : 4.r,
                                          ),
                                        ),
                                        border: Border.all(
                                          color: PBMCTheme.primaryLight
                                              .withValues(alpha: 0.4),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: PBMCTheme.primaryColor
                                                .withValues(alpha: 0.12),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        msg['text'],
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          color: PBMCTheme.textPrimary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                    if (timestamp != null)
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.w,
                                          vertical: 2.h,
                                        ),
                                        child: Text(
                                          _formatTimestamp(timestamp),
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            color: PBMCTheme.textSecondary
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      if (_isTyping) _buildTypingIndicator(),

                      // Quick Reply Suggestions
                      if (_messages.length == 1 && !_isTyping)
                        _buildQuickReplies(),

                      // Input (safe above system insets/keyboard)
                      SafeArea(top: false, child: _buildInputField()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(-20 * (1 - value), 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Padding(
        padding: EdgeInsets.only(left: 16.w, bottom: 16.h, right: 16.w),
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.easeInOut,
              builder: (context, value, child) {
                return Container(
                  width: 52.w,
                  height: 38.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        PBMCTheme.primaryLight.withValues(alpha: 0.25 * value),
                        PBMCTheme.primaryColor.withValues(alpha: 0.18 * value),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(19.r),
                    border: Border.all(
                      color: PBMCTheme.primaryLight.withValues(
                        alpha: 0.3 * value,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        return TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 600),
                          tween: Tween(begin: 0.0, end: 1.0),
                          curve: Curves.easeInOut,
                          builder: (context, animValue, _) {
                            final offset =
                                (animValue * 2 * math.pi) + (i * 0.6);
                            final scale =
                                0.7 + (0.5 * (0.5 + 0.5 * math.sin(offset)));

                            return Padding(
                              padding: EdgeInsets.symmetric(horizontal: 2.5.w),
                              child: Transform.scale(
                                scale: scale,
                                child: Container(
                                  width: 7.w,
                                  height: 7.w,
                                  decoration: BoxDecoration(
                                    color: PBMCTheme.primaryColor,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: PBMCTheme.primaryColor
                                            .withValues(alpha: 0.3),
                                        blurRadius: 3,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ),
                );
              },
            ),
            SizedBox(width: 10.w),
            Text(
              "Thinking...",
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 13.sp,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickReplies() {
    final quickReplies = [
      {'emoji': '😔', 'text': 'Feeling low'},
      {'emoji': '😰', 'text': 'Feeling anxious'},
      {'emoji': '😴', 'text': 'Sleep issues'},
      {'emoji': '💭', 'text': 'Need to talk'},
    ];

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.h),
              child: Text(
                'Quick Replies',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: PBMCTheme.motherTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: quickReplies.asMap().entries.map((entry) {
                final index = entry.key;
                final reply = entry.value;

                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 400 + (index * 100)),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.easeOutBack,
                  builder: (context, animValue, child) {
                    return Transform.scale(scale: animValue, child: child);
                  },
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        _messageController.text = reply['text']!;
                        _sendMessage(reply['text']!);
                      },
                      borderRadius: BorderRadius.circular(20.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              PBMCTheme.motherPrimary.withValues(alpha: 0.15),
                              PBMCTheme.motherSecondary.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: PBMCTheme.motherPrimary.withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              reply['emoji']!,
                              style: TextStyle(fontSize: 16.sp),
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              reply['text']!,
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: PBMCTheme.motherTextPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField() {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.only(
        left: 16.w,
        right: 16.w,
        top: 14.h,
        bottom: 14.h + (bottomInset > 0 ? 0 : 6.h),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PBMCTheme.cardColor.withValues(alpha: 0.0),
            PBMCTheme.cardColor.withValues(alpha: 0.95),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: PBMCTheme.primaryLight.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: PBMCTheme.scaffoldBackground.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    PBMCTheme.scaffoldBackground.withValues(alpha: 0.8),
                    PBMCTheme.scaffoldBackground.withValues(alpha: 0.6),
                  ],
                ),
                borderRadius: BorderRadius.circular(28.r),
                border: Border.all(
                  color: PBMCTheme.primaryLight.withValues(alpha: 0.25),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: PBMCTheme.primaryColor.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: "Share your feelings here... 💭",
                  hintStyle: TextStyle(
                    color: PBMCTheme.textSecondary.withValues(alpha: 0.7),
                    fontSize: 15.sp,
                  ),
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 14.h,
                  ),
                  border: InputBorder.none,
                ),
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontSize: 15.sp,
                  height: 1.4,
                ),
                maxLines: 5,
                minLines: 1,
                textInputAction: TextInputAction.send,
                onSubmitted: (text) => _sendMessage(text),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 1500),
            tween: Tween(begin: 0.0, end: 1.0),
            curve: Curves.easeInOut,
            builder: (context, pulseValue, child) {
              final pulse = 0.5 + 0.5 * math.sin(pulseValue * 2 * math.pi);
              return Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: PBMCTheme.primaryColor.withValues(
                        alpha: 0.3 + (0.2 * pulse),
                      ),
                      blurRadius: 12 + (4 * pulse),
                      spreadRadius: 1 + (2 * pulse),
                    ),
                  ],
                ),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 400),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.easeOutBack,
                  builder: (context, scaleValue, _) {
                    return Transform.scale(
                      scale: scaleValue,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: PBMCTheme.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _sendMessage(_messageController.text),
                            borderRadius: BorderRadius.circular(30.r),
                            child: Padding(
                              padding: EdgeInsets.all(15.w),
                              child: Icon(
                                Icons.send_rounded,
                                color: PBMCTheme.textPrimary,
                                size: 22.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
