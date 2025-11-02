import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class NutritionistChatScreen extends StatefulWidget {
  final String motherId;
  final String motherName;
  final String? motherAvatarUrl;
  final String chatId;

  const NutritionistChatScreen({
    super.key,
    required this.motherId,
    required this.motherName,
    this.motherAvatarUrl,
    required this.chatId,
  });

  @override
  State<NutritionistChatScreen> createState() => _NutritionistChatScreenState();
}

class _NutritionistChatScreenState extends State<NutritionistChatScreen>
    with SingleTickerProviderStateMixin {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late String nutritionistId;
  bool _isSending = false;
  bool _isTyping = false;
  Timer? _typingDebounce;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String? _planTitle;

  @override
  void initState() {
    super.initState();
    nutritionistId = FirebaseAuth.instance.currentUser?.uid ?? '';

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();
    _markMessagesAsRead();
    _fetchPlanInfo();
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchPlanInfo() async {
    try {
      // Get the latest message to find plan info
      final messages = await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .collection('messages')
          .where('planTitle', isNotEqualTo: null)
          .limit(1)
          .get();

      if (messages.docs.isNotEmpty) {
        setState(() {
          _planTitle = messages.docs.first.data()['planTitle'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching plan info: $e');
    }
  }

  Future<void> _markMessagesAsRead() async {
    try {
      final unreadMessages = await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .collection('messages')
          .where('senderId', isEqualTo: widget.motherId)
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
      final message = {
        'senderId': nutritionistId,
        'receiverId': widget.motherId,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      };

      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .collection('messages')
          .add(message);

      // Update chat metadata
      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .set({
        'motherId': widget.motherId,
        'nutritionistId': nutritionistId,
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': nutritionistId,
      }, SetOptions(merge: true));

      // Send notification to mother
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': widget.motherId,
        'type': 'nutrition_chat',
        'title': 'New Message from Nutritionist',
        'message': 'Your nutritionist has replied',
        'chatId': widget.chatId,
        'senderId': nutritionistId,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });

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
        mainAxisAlignment:
            isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine && showAvatar)
            CircleAvatar(
              radius: 16,
              backgroundColor: PBMCTheme.primaryColor.withOpacity(0.3),
              backgroundImage: (widget.motherAvatarUrl != null &&
                      widget.motherAvatarUrl!.isNotEmpty)
                  ? NetworkImage(widget.motherAvatarUrl!)
                  : null,
              child: (widget.motherAvatarUrl == null ||
                      widget.motherAvatarUrl!.isEmpty)
                  ? Text(
                      widget.motherName.isNotEmpty
                          ? widget.motherName[0].toUpperCase()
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
                    ? const LinearGradient(
                        colors: [
                          Color(0xFF9B7AAB),
                          Color(0xFF7A5F8A),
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
                crossAxisAlignment:
                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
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
                          message['read'] == true
                              ? Icons.done_all
                              : Icons.done,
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
    if (_planTitle == null) return const SizedBox.shrink();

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
                  'Recovery Plan Discussion',
                  style: TextStyle(
                    fontSize: 12,
                    color: PBMCTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _planTitle!,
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
              tag: 'mother_${widget.motherId}',
              child: CircleAvatar(
                radius: 20,
                backgroundColor: PBMCTheme.primaryColor,
                backgroundImage: (widget.motherAvatarUrl != null &&
                        widget.motherAvatarUrl!.isNotEmpty)
                    ? NetworkImage(widget.motherAvatarUrl!)
                    : null,
                child: (widget.motherAvatarUrl == null ||
                        widget.motherAvatarUrl!.isEmpty)
                    ? Text(
                        widget.motherName.isNotEmpty
                            ? widget.motherName[0].toUpperCase()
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
                    widget.motherName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Mother',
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
                    'Chat Information',
                    style: TextStyle(color: PBMCTheme.accentColor),
                  ),
                  content: Text(
                    'This is a secure chat with ${widget.motherName} to discuss recovery plans and provide nutritional guidance.',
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
                      .doc(widget.chatId)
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
                              'Send a message to ${widget.motherName}',
                              style: TextStyle(
                                color: PBMCTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    WidgetsBinding.instance
                        .addPostFrameCallback((_) => _scrollToBottom());

                    return ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message =
                            messages[index].data() as Map<String, dynamic>;
                        final isMine = message['senderId'] == nutritionistId;

                        final showAvatar = index == messages.length - 1 ||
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
                            style: const TextStyle(color: PBMCTheme.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'Type your response...',
                              hintStyle: TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 12),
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
                                    color: PBMCTheme.primaryColor
                                        .withOpacity(0.4),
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
                              : const Icon(
                                  Iconsax.send_1,
                                  color: Colors.white,
                                ),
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
