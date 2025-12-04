import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/constants/api_constants.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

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

  // Gemini API setup
  late final GenerativeModel _model;
  late final ChatSession _chat;

  List<Map<String, dynamic>> _messages = [
    {
      'text':
          "Hello 🌸 I'm here to support you through Postpartum Depression (PPD). Share your feelings openly, and I'll provide compassionate guidance and coping strategies.",
      'isBot': true,
    },
  ];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize Gemini
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: ApiConstants.geminiApiKey,
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.medium),
      ],
      systemInstruction: Content.system(
        'You are a compassionate mental health support assistant specializing in Postpartum Depression (PPD). '
        'Your role is to provide empathetic, supportive, and evidence-based guidance to new mothers. '
        'Always be kind, understanding, and non-judgmental. Offer coping strategies, emotional support, '
        'and helpful resources. If someone expresses thoughts of self-harm or severe crisis, '
        'immediately encourage them to contact emergency services or crisis hotlines. '
        'Keep responses concise, warm, and supportive. Use emojis occasionally to convey warmth.',
      ),
    );

    _chat = _model.startChat();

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

  void _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({'text': text, 'isBot': false});
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    try {
      // Send message to Gemini API
      final response = await _chat.sendMessage(Content.text(text));
      final botResponse =
          response.text ?? "I'm here to help. Could you please rephrase that?";

      if (mounted) {
        setState(() {
          _messages.add({'text': botResponse, 'isBot': true});
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      // Handle errors gracefully
      if (mounted) {
        setState(() {
          _messages.add({
            'text':
                "I'm having trouble connecting right now. Please try again in a moment. "
                "If you need immediate help, please contact a crisis hotline. 💜",
            'isBot': true,
          });
          _isTyping = false;
        });
        _scrollToBottom();
      }
      debugPrint('Gemini API Error: $e');
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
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
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true, // <-- ensures space for keyboard
      body: SizedBox.expand(
        child: PBMCTheme.buildBackground(
          withDecorations: true,
          withSafeArea: false,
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
                        gradient: PBMCTheme.cardGradient,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(
                          color: PBMCTheme.primaryLight.withValues(alpha: 0.3),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: PBMCTheme.primaryColor.withValues(
                              alpha: 0.2,
                            ),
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
                                    PBMCTheme.primaryColor.withValues(
                                      alpha: 0.2,
                                    ),
                                    PBMCTheme.primaryDark.withValues(
                                      alpha: 0.1,
                                    ),
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18.sp,
                                color: PBMCTheme.primaryLight,
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Container(
                            padding: EdgeInsets.all(10.w),
                            decoration: BoxDecoration(
                              gradient: PBMCTheme.primaryGradient,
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
                              color: PBMCTheme.textPrimary,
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
                                    color: PBMCTheme.textPrimary,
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
                                        color: PBMCTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
                          16.h + 72.h, // <-- reserve space for input bar
                        ),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isBot = msg['isBot'] as bool;
                          return Align(
                            alignment: isBot
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: Container(
                              margin: EdgeInsets.symmetric(vertical: 6.h),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                gradient: isBot
                                    ? PBMCTheme.cardGradient
                                    : PBMCTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                  color: PBMCTheme.primaryLight.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: PBMCTheme.primaryColor.withValues(
                                      alpha: 0.08,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                msg['text'],
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  color: PBMCTheme.textPrimary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    if (_isTyping) _buildTypingIndicator(),

                    // Input (safe above system insets/keyboard)
                    SafeArea(top: false, child: _buildInputField()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: EdgeInsets.only(left: 16.w, bottom: 16.h, right: 16.w),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 800),
            tween: Tween(begin: 0.0, end: 1.0),
            curve: Curves.easeInOut,
            builder: (context, value, child) {
              return Container(
                width: 48.w,
                height: 36.h,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      PBMCTheme.primaryLight.withValues(alpha: 0.2 * value),
                      PBMCTheme.primaryColor.withValues(alpha: 0.15 * value),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18.r),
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
                          final offset = (animValue * 2 * math.pi) + (i * 0.6);
                          final scale =
                              0.8 + (0.4 * (0.5 + 0.5 * math.sin(offset)));

                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2.w),
                            child: Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 6.w,
                                height: 6.w,
                                decoration: BoxDecoration(
                                  color: PBMCTheme.primaryColor,
                                  shape: BoxShape.circle,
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
          SizedBox(width: 8.w),
          Text(
            "Typing...",
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 13.sp,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField() {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.only(
        left: 16.w,
        right: 16.w,
        top: 12.h,
        bottom: 12.h + (bottomInset > 0 ? 0 : 6.h),
      ),
      decoration: BoxDecoration(
        color: PBMCTheme.cardColor,
        border: Border(
          top: BorderSide(
            color: PBMCTheme.primaryLight.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    PBMCTheme.scaffoldBackground.withValues(alpha: 0.7),
                    PBMCTheme.scaffoldBackground.withValues(alpha: 0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(28.r),
                border: Border.all(
                  color: PBMCTheme.primaryLight.withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: "Share your feelings here... 💭",
                  hintStyle: TextStyle(
                    color: PBMCTheme.textSecondary,
                    fontSize: 15.sp,
                  ),
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 14.h,
                  ),
                  border: InputBorder.none,
                ),
                style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 15.sp),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (text) => _sendMessage(text),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 300),
            tween: Tween(begin: 0.0, end: 1.0),
            curve: Curves.easeOutBack,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: PBMCTheme.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: PBMCTheme.primaryColor.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _sendMessage(_messageController.text),
                      borderRadius: BorderRadius.circular(30.r),
                      child: Padding(
                        padding: EdgeInsets.all(14.w),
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
        ],
      ),
    );
  }
}
