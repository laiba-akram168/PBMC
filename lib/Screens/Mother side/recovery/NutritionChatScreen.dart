import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/utils/push_notification_helper.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class NutritionChatScreen extends StatefulWidget {
  final String nutritionistId;
  final String nutritionistName;
  final String? nutritionistAvatarUrl;
  final String? planId;
  final String? planTitle;

  const NutritionChatScreen({
    super.key,
    required this.nutritionistId,
    required this.nutritionistName,
    this.nutritionistAvatarUrl,
    this.planId,
    this.planTitle,
  });

  @override
  State<NutritionChatScreen> createState() => _NutritionChatScreenState();
}

class _NutritionChatScreenState extends State<NutritionChatScreen>
    with SingleTickerProviderStateMixin {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late String chatId;
  late String motherId;
  bool _isSending = false;
  bool _isTyping = false;
  Timer? _typingDebounce;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    motherId = FirebaseAuth.instance.currentUser?.uid ?? '';
    chatId = _buildChatId(motherId, widget.nutritionistId);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();
    _markMessagesAsRead();
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String _buildChatId(String a, String b) =>
      (a.compareTo(b) < 0) ? '${a}_$b' : '${b}_$a';

  Future<void> _markMessagesAsRead() async {
    try {
      final unreadMessages = await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(chatId)
          .collection('messages')
          .where('senderId', isEqualTo: widget.nutritionistId)
          .where('read', isEqualTo: false)
          .get();

      for (var doc in unreadMessages.docs) {
        await doc.reference.update({'read': true});
      }
    } catch (e) {
      debugPrint('Error marking messages as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      // Debug logging
      debugPrint('💬 [MOTHER] Sending message to nutritionist');
      debugPrint('💬 [MOTHER] Chat ID: $chatId');
      debugPrint('💬 [MOTHER] Mother ID: $motherId');
      debugPrint('💬 [MOTHER] Nutritionist ID: ${widget.nutritionistId}');
      debugPrint('💬 [MOTHER] Message: $text');

      final message = {
        'senderId': motherId,
        'receiverId': widget.nutritionistId,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'planId': widget.planId,
        'planTitle': widget.planTitle,
      };

      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(chatId)
          .collection('messages')
          .add(message);

      debugPrint('✅ [MOTHER] Message saved to Firestore');

      // Fetch mother's profile info for the chat metadata
      final motherDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      final motherName = motherDoc.data()?['name'] ?? 'Mother';
      final motherAvatarUrl = motherDoc.data()?['profileImageUrl'];

      // Update chat metadata
      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(chatId)
          .set({
            'motherId': motherId,
            'motherName': motherName,
            'motherAvatarUrl': motherAvatarUrl,
            'nutritionistId': widget.nutritionistId,
            'nutritionistName': widget.nutritionistName,
            'lastMessage': text,
            'lastMessageTime': FieldValue.serverTimestamp(),
            'lastSenderId': motherId,
          }, SetOptions(merge: true));

      debugPrint('✅ [MOTHER] Chat metadata updated');
      debugPrint('✅ [MOTHER] Nutritionist should see chat with ID: $chatId');

      // 📱 Send notification using our helper
      try {
        await PushNotificationHelper.notifyNutritionistNewMessage(
          nutritionistId: widget.nutritionistId,
          motherName: motherName,
          messagePreview: text,
        );
        debugPrint('✅ [MOTHER] Notification sent to nutritionist');
      } catch (notifError) {
        debugPrint('⚠️ Failed to send notification: $notifError');
      }

      _textCtrl.clear();
      setState(() => _isTyping = false);
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 60,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onTextChanged(String text) {
    if (text.isNotEmpty && !_isTyping) {
      setState(() => _isTyping = true);
    } else if (text.isEmpty && _isTyping) {
      setState(() => _isTyping = false);
    }
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final dt = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inDays > 0) {
      return DateFormat('MMM d, h:mm a').format(dt);
    } else {
      return DateFormat('h:mm a').format(dt);
    }
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> message,
    bool isMine,
    bool showAvatar,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: Row(
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine && showAvatar)
            CircleAvatar(
              radius: 16,
              backgroundColor: PBMCTheme.primaryColor.withOpacity(0.3),
              backgroundImage:
                  (widget.nutritionistAvatarUrl != null &&
                      widget.nutritionistAvatarUrl!.isNotEmpty)
                  ? NetworkImage(widget.nutritionistAvatarUrl!)
                  : null,
              child:
                  (widget.nutritionistAvatarUrl == null ||
                      widget.nutritionistAvatarUrl!.isEmpty)
                  ? Text(
                      widget.nutritionistName.isNotEmpty
                          ? widget.nutritionistName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 14),
                    )
                  : null,
            )
          else if (!isMine)
            const SizedBox(width: 32),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isMine
                    ? LinearGradient(
                        colors: [
                          PBMCTheme.motherPrimary,
                          PBMCTheme.motherSecondary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isMine ? null : PBMCTheme.cardColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isMine ? 20 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: !isMine
                    ? Border.all(
                        color: PBMCTheme.primaryColor.withOpacity(0.3),
                        width: 1,
                      )
                    : null,
              ),
              child: Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: isMine ? Colors.white : PBMCTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message['timestamp']),
                        style: TextStyle(
                          fontSize: 11,
                          color: isMine
                              ? Colors.white.withOpacity(0.8)
                              : PBMCTheme.textSecondary,
                        ),
                      ),
                      if (isMine) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message['read'] == true ? Icons.done_all : Icons.done,
                          size: 14,
                          color: message['read'] == true
                              ? PBMCTheme.successColor
                              : Colors.white.withOpacity(0.6),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMine) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildPlanContext() {
    if (widget.planTitle == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            PBMCTheme.primaryColor.withOpacity(0.2),
            PBMCTheme.secondaryColor.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: PBMCTheme.accentColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Iconsax.document_text,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discussing Plan',
                  style: TextStyle(
                    fontSize: 12,
                    color: PBMCTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.planTitle!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.accentColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Hero(
              tag: 'nutritionist_${widget.nutritionistId}',
              child: CircleAvatar(
                radius: 20,
                backgroundColor: PBMCTheme.primaryColor,
                backgroundImage:
                    (widget.nutritionistAvatarUrl != null &&
                        widget.nutritionistAvatarUrl!.isNotEmpty)
                    ? NetworkImage(widget.nutritionistAvatarUrl!)
                    : null,
                child:
                    (widget.nutritionistAvatarUrl == null ||
                        widget.nutritionistAvatarUrl!.isEmpty)
                    ? Text(
                        widget.nutritionistName.isNotEmpty
                            ? widget.nutritionistName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.nutritionistName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Nutritionist',
                    style: TextStyle(
                      fontSize: 12,
                      color: PBMCTheme.accentColor.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.info_circle, color: Colors.white),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: PBMCTheme.cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text(
                    'About this Chat',
                    style: TextStyle(color: PBMCTheme.accentColor),
                  ),
                  content: Text(
                    'This is a secure chat with your nutritionist to discuss your recovery plan, ask questions, and get personalized guidance.',
                    style: TextStyle(color: PBMCTheme.textSecondary),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Got it',
                        style: TextStyle(color: PBMCTheme.primaryColor),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildPlanContext(),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('nutrition_chats')
                      .doc(chatId)
                      .collection('messages')
                      .orderBy('timestamp', descending: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error loading messages',
                          style: TextStyle(color: PBMCTheme.errorColor),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: PBMCTheme.primaryColor,
                        ),
                      );
                    }

                    final messages = snapshot.data!.docs;

                    if (messages.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: PBMCTheme.primaryColor.withOpacity(0.2),
                              ),
                              child: const Icon(
                                Iconsax.message,
                                size: 60,
                                color: PBMCTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Start the conversation',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Ask questions about your recovery plan',
                              style: TextStyle(color: PBMCTheme.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _scrollToBottom(),
                    );

                    return ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message =
                            messages[index].data() as Map<String, dynamic>;
                        final isMine = message['senderId'] == motherId;

                        final showAvatar =
                            index == messages.length - 1 ||
                            (messages[index + 1].data()
                                    as Map<String, dynamic>)['senderId'] !=
                                message['senderId'];

                        return _buildMessageBubble(message, isMine, showAvatar);
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  border: Border(
                    top: BorderSide(
                      color: PBMCTheme.primaryColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: PBMCTheme.scaffoldBackground,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: _isTyping
                                  ? PBMCTheme.primaryColor
                                  : PBMCTheme.dividerColor,
                              width: 1.5,
                            ),
                          ),
                          child: TextField(
                            controller: _textCtrl,
                            style: const TextStyle(
                              color: PBMCTheme.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ask about your recovery plan...',
                              hintStyle: TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                            maxLines: null,
                            textInputAction: TextInputAction.newline,
                            onChanged: _onTextChanged,
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          gradient: PBMCTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: _isTyping
                              ? [
                                  BoxShadow(
                                    color: PBMCTheme.primaryColor.withOpacity(
                                      0.4,
                                    ),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : [],
                        ),
                        child: IconButton(
                          onPressed: _isSending ? null : _sendMessage,
                          icon: _isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Iconsax.send_1, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
