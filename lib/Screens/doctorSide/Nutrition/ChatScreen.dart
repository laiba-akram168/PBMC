import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/utils/push_notification_helper.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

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
  final _audioRecorder = AudioRecorder();
  final _audioPlayer = AudioPlayer();
  late String nutritionistId;
  bool _isSending = false;
  bool _isTyping = false;
  bool _isRecording = false;
  String? _currentlyPlayingUrl;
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
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();
    _initializeRecorder();
    _markMessagesAsRead();
    _fetchPlanInfo();
  }

  Future<void> _initializeRecorder() async {
    // Check if recorder has permission
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      await Permission.microphone.request();
    }
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _animationController.dispose();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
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

  Future<void> _sendMessage({
    String? text,
    String? audioUrl,
    String? documentUrl,
    String? documentName,
  }) async {
    if ((text?.trim().isEmpty ?? true) &&
        audioUrl == null &&
        documentUrl == null)
      return;
    if (_isSending) return;

    setState(() => _isSending = true);

    try {
      final messageData = <String, dynamic>{
        'senderId': nutritionistId,
        'receiverId': widget.motherId,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      };

      if (text != null && text.trim().isNotEmpty) {
        messageData['text'] = text.trim();
        messageData['type'] = 'text';
      } else if (audioUrl != null) {
        messageData['audioUrl'] = audioUrl;
        messageData['type'] = 'audio';
      } else if (documentUrl != null) {
        messageData['documentUrl'] = documentUrl;
        messageData['documentName'] = documentName ?? 'Document';
        messageData['type'] = 'document';
      }

      if (_planTitle != null) {
        messageData['planTitle'] = _planTitle;
      }

      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .collection('messages')
          .add(messageData);

      // Update chat metadata
      await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
          .set({
            'motherId': widget.motherId,
            'nutritionistId': nutritionistId,
            'lastMessage':
                text ?? (audioUrl != null ? '🎵 Audio message' : '📄 Document'),
            'lastMessageTime': FieldValue.serverTimestamp(),
            'lastSenderId': nutritionistId,
          }, SetOptions(merge: true));

      // 📱 Send notification to mother using helper
      try {
        // Get nutritionist name
        final nutritionistDoc = await FirebaseFirestore.instance
            .collection('doctor-profiles')
            .doc(nutritionistId)
            .get();
        final nutritionistData = nutritionistDoc.data();
        final nutritionistName =
            nutritionistData?['name'] ??
            nutritionistData?['fullName'] ??
            'Your Nutritionist';

        final messagePreview =
            text ?? (audioUrl != null ? '🎵 Audio message' : '📄 Document');

        await PushNotificationHelper.notifyMotherNewMessage(
          motherId: widget.motherId,
          nutritionistName: nutritionistName,
          messagePreview: messagePreview,
        );
        debugPrint('✅ [NUTRITIONIST] Notification sent to mother');
      } catch (notifError) {
        debugPrint('⚠️ Failed to send notification: $notifError');
      }

      if (text != null) {
        _textCtrl.clear();
      }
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

  Future<void> _pickAndSendDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.isNotEmpty) {
        final file = File(result.files.single.path!);
        final fileName = result.files.single.name;

        setState(() => _isSending = true);

        // Upload to Firebase Storage
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('nutrition_chats')
            .child(widget.chatId)
            .child('documents')
            .child('${DateTime.now().millisecondsSinceEpoch}_$fileName');

        final uploadTask = await storageRef.putFile(file);
        final downloadUrl = await uploadTask.ref.getDownloadURL();

        await _sendMessage(documentUrl: downloadUrl, documentName: fileName);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload document: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _audioRecorder.hasPermission();
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        if (status != PermissionStatus.granted) {
          throw Exception('Microphone permission not granted');
        }
      }

      final directory = await getTemporaryDirectory();
      final filePath =
          '${directory.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );
      setState(() => _isRecording = true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start recording: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _stopRecordingAndSend() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() => _isRecording = false);

      if (path != null && path.isNotEmpty) {
        setState(() => _isSending = true);

        final file = File(path);
        final fileName = 'audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

        // Upload to Firebase Storage
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('nutrition_chats')
            .child(widget.chatId)
            .child('audio')
            .child(fileName);

        final uploadTask = await storageRef.putFile(file);
        final downloadUrl = await uploadTask.ref.getDownloadURL();

        await _sendMessage(audioUrl: downloadUrl);

        // Clean up temp file
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send audio: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _playAudio(String url) async {
    try {
      if (_currentlyPlayingUrl == url) {
        await _audioPlayer.stop();
        setState(() => _currentlyPlayingUrl = null);
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(url));
        setState(() => _currentlyPlayingUrl = url);

        _audioPlayer.onPlayerComplete.listen((_) {
          setState(() => _currentlyPlayingUrl = null);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to play audio: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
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
    final messageType = message['type'] ?? 'text';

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
              backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.3),
              backgroundImage:
                  (widget.motherAvatarUrl != null &&
                      widget.motherAvatarUrl!.isNotEmpty)
                  ? NetworkImage(widget.motherAvatarUrl!)
                  : null,
              child:
                  (widget.motherAvatarUrl == null ||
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
                    ? LinearGradient(
                        colors: [
                          PBMCTheme.primaryColor,
                          PBMCTheme.primaryColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isMine ? null : PBMCTheme.motherDark,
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
                        color: PBMCTheme.motherPrimary.withOpacity(0.3),
                        width: 1,
                      )
                    : null,
              ),
              child: Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (messageType == 'text')
                    Text(
                      message['text'] ?? '',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: isMine ? Colors.white : PBMCTheme.textPrimary,
                      ),
                    )
                  else if (messageType == 'audio')
                    _buildAudioPlayer(message['audioUrl'], isMine)
                  else if (messageType == 'document')
                    _buildDocumentPreview(
                      message['documentUrl'],
                      message['documentName'] ?? 'Document',
                      isMine,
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

  Widget _buildAudioPlayer(String? audioUrl, bool isMine) {
    if (audioUrl == null) return const SizedBox.shrink();

    final isPlaying = _currentlyPlayingUrl == audioUrl;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            isPlaying ? Icons.stop : Icons.play_arrow,
            color: isMine ? Colors.white : PBMCTheme.motherPrimary,
          ),
          onPressed: () => _playAudio(audioUrl),
        ),
        Icon(
          Iconsax.microphone,
          color: isMine
              ? Colors.white.withOpacity(0.8)
              : PBMCTheme.motherPrimary,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          'Audio message',
          style: TextStyle(
            color: isMine ? Colors.white : PBMCTheme.textPrimary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentPreview(
    String? documentUrl,
    String documentName,
    bool isMine,
  ) {
    if (documentUrl == null) return const SizedBox.shrink();

    return InkWell(
      onTap: () {
        // Open document
        // You can use url_launcher package to open the document
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Iconsax.document,
            color: isMine ? Colors.white : PBMCTheme.motherPrimary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              documentName,
              style: TextStyle(
                color: isMine ? Colors.white : PBMCTheme.textPrimary,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
            PBMCTheme.motherPrimary.withOpacity(0.2),
            PBMCTheme.motherTextSecondary.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: PBMCTheme.motherTextPrimary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: PBMCTheme.motherPrimary,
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
                    color: PBMCTheme.motherTextPrimary,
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
        backgroundColor: PBMCTheme.motherDark,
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
                backgroundColor: PBMCTheme.motherPrimary,
                backgroundImage:
                    (widget.motherAvatarUrl != null &&
                        widget.motherAvatarUrl!.isNotEmpty)
                    ? NetworkImage(widget.motherAvatarUrl!)
                    : null,
                child:
                    (widget.motherAvatarUrl == null ||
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
                      color: PBMCTheme.motherTextPrimary.withOpacity(0.8),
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
                  backgroundColor: PBMCTheme.motherDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text(
                    'Chat Information',
                    style: TextStyle(color: PBMCTheme.motherTextPrimary),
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
                        style: TextStyle(color: PBMCTheme.motherPrimary),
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
                          color: PBMCTheme.motherPrimary,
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
                                color: PBMCTheme.motherPrimary.withOpacity(0.2),
                              ),
                              child: const Icon(
                                Iconsax.message,
                                size: 60,
                                color: PBMCTheme.motherPrimary,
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
                        final isMine = message['senderId'] == nutritionistId;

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
                  color: PBMCTheme.motherDark,
                  border: Border(
                    top: BorderSide(
                      color: PBMCTheme.motherPrimary.withOpacity(0.3),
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
                      IconButton(
                        icon: const Icon(
                          Iconsax.document_upload,
                          color: PBMCTheme.motherPrimary,
                        ),
                        onPressed: _isSending ? null : _pickAndSendDocument,
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: PBMCTheme.scaffoldBackground,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: _isTyping
                                  ? PBMCTheme.motherPrimary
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
                              hintText: 'Type your response...',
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
                            onSubmitted: (_) =>
                                _sendMessage(text: _textCtrl.text),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_isRecording)
                        Container(
                          decoration: BoxDecoration(
                            color: PBMCTheme.errorColor,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: _stopRecordingAndSend,
                            icon: const Icon(Icons.stop, color: Colors.white),
                          ),
                        )
                      else if (_textCtrl.text.trim().isEmpty)
                        Container(
                          decoration: BoxDecoration(
                            gradient: PBMCTheme.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: _isSending ? null : _startRecording,
                            icon: const Icon(
                              Iconsax.microphone,
                              color: Colors.white,
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            gradient: PBMCTheme.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: _isTyping
                                ? [
                                    BoxShadow(
                                      color: PBMCTheme.motherPrimary
                                          .withOpacity(0.4),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: IconButton(
                            onPressed: _isSending
                                ? null
                                : () => _sendMessage(text: _textCtrl.text),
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
