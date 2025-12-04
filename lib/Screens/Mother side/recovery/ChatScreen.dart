import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ChatScreen extends StatefulWidget {
  final String nutritionistId;
  final String nutritionistName;
  final String? nutritionistAvatarUrl;
  final String chatId;
  final String? planTitle;

  const ChatScreen({
    super.key,
    required this.nutritionistId,
    required this.nutritionistName,
    this.nutritionistAvatarUrl,
    required this.chatId,
    this.planTitle,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with SingleTickerProviderStateMixin {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _audioRecorder = AudioRecorder();
  final _audioPlayer = AudioPlayer();
  late String motherId;
  bool _isSending = false;
  bool _isTyping = false;
  bool _isRecording = false;
  String? _currentlyPlayingUrl;
  Timer? _typingDebounce;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    motherId = FirebaseAuth.instance.currentUser?.uid ?? '';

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

  Future<void> _markMessagesAsRead() async {
    try {
      final unreadMessages = await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(widget.chatId)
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
        'senderId': motherId,
        'receiverId': widget.nutritionistId,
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

      if (widget.planTitle != null) {
        messageData['planTitle'] = widget.planTitle;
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
            'motherId': motherId,
            'nutritionistId': widget.nutritionistId,
            'lastMessage':
                text ?? (audioUrl != null ? '🎵 Audio message' : '📄 Document'),
            'lastMessageTime': FieldValue.serverTimestamp(),
            'lastSenderId': motherId,
          }, SetOptions(merge: true));

      // Send notification to nutritionist
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': widget.nutritionistId,
        'type': 'nutrition_chat',
        'title': 'New Message from Mother',
        'message': 'You have a new message',
        'chatId': widget.chatId,
        'senderId': motherId,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });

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
                    ? const LinearGradient(
                        colors: [Color(0xFF9B7AAB), Color(0xFF7A5F8A)],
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
            color: isMine ? Colors.white : PBMCTheme.primaryColor,
          ),
          onPressed: () => _playAudio(audioUrl),
        ),
        Icon(
          Iconsax.microphone,
          color: isMine
              ? Colors.white.withOpacity(0.8)
              : PBMCTheme.primaryColor,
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
            color: isMine ? Colors.white : PBMCTheme.primaryColor,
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
            child: Icon(
              Iconsax.document_text,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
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
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? PBMCTheme.scaffoldBackground
              : const Color(0xFFF5F5F5),
          appBar: AppBar(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? PBMCTheme.cardColor
                : Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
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
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black87,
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
          ),
          body: PBMCTheme.buildBackground(
            context: context,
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
                                    color: PBMCTheme.primaryColor.withOpacity(
                                      0.2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Iconsax.message,
                                    size: 60,
                                    color: PBMCTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Start the conversation',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? PBMCTheme.textPrimary
                                        : const Color(0xFF2A1E33),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Send a message to ${widget.nutritionistName}',
                                  style: TextStyle(
                                    color: PBMCTheme.textSecondary,
                                  ),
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

                            return _buildMessageBubble(
                              message,
                              isMine,
                              showAvatar,
                            );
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
                          IconButton(
                            icon: const Icon(
                              Iconsax.document_upload,
                              color: PBMCTheme.primaryColor,
                            ),
                            onPressed: _isSending ? null : _pickAndSendDocument,
                          ),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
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
                                style: TextStyle(
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? PBMCTheme.textPrimary
                                      : const Color(0xFF2A1E33),
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Type your message...',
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
                                icon: Icon(
                                  Icons.stop,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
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
                                icon: Icon(
                                  Iconsax.microphone,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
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
                                          color: PBMCTheme.primaryColor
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
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color:
                                              Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      )
                                    : Icon(
                                        Iconsax.send_1,
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black87,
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
      },
    );
  }
}
