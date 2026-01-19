import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/core/local_notify.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class DoctorTherapyChatScreen extends StatefulWidget {
  final String motherId;
  final String motherName;
  final String? motherAvatarUrl;
  final String? appointmentId;

  const DoctorTherapyChatScreen({
    super.key,
    required this.motherId,
    required this.motherName,
    this.motherAvatarUrl,
    this.appointmentId,
  });

  @override
  State<DoctorTherapyChatScreen> createState() =>
      _DoctorTherapyChatScreenState();
}

class _DoctorTherapyChatScreenState extends State<DoctorTherapyChatScreen>
    with SingleTickerProviderStateMixin {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late String chatId;
  late String doctorId;
  bool _isSending = false;
  bool _isTyping = false;
  Timer? _typingDebounce;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    doctorId = FirebaseAuth.instance.currentUser?.uid ?? '';
    chatId = _buildChatId(widget.motherId, doctorId);

    // 🐛 Debug: Log chat initialization
    debugPrint('💬 [DOCTOR CHAT] Initialized');
    debugPrint('   doctorId: $doctorId');
    debugPrint('   motherId: ${widget.motherId}');
    debugPrint('   chatId: $chatId');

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
          .collection('therapy_chats')
          .doc(chatId)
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
    String? imageUrl,
    String? documentUrl,
    String? documentName,
  }) async {
    if ((text?.trim().isEmpty ?? true) &&
        imageUrl == null &&
        documentUrl == null)
      return;
    if (_isSending) return;

    setState(() => _isSending = true);

    try {
      // Fetch doctor's profile info
      final doctorDoc = await FirebaseFirestore.instance
          .collection('Doctors')
          .doc(doctorId)
          .get();

      final doctorName =
          doctorDoc.data()?['name'] ??
          doctorDoc.data()?['displayName'] ??
          'Doctor';
      final doctorAvatarUrl = doctorDoc.data()?['profileImageUrl'];

      final message = <String, dynamic>{
        'senderId': doctorId,
        'receiverId': widget.motherId,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      };

      if (text != null && text.trim().isNotEmpty) {
        message['text'] = text.trim();
        message['type'] = 'text';
      } else if (imageUrl != null) {
        message['imageUrl'] = imageUrl;
        message['type'] = 'image';
      } else if (documentUrl != null) {
        message['documentUrl'] = documentUrl;
        message['documentName'] = documentName ?? 'Document';
        message['type'] = 'document';
      }

      if (widget.appointmentId != null) {
        message['appointmentId'] = widget.appointmentId;
      }

      debugPrint('💬 [DOCTOR] Sending message to chatId: $chatId');
      debugPrint('   senderId: $doctorId');
      debugPrint('   receiverId: ${widget.motherId}');
      debugPrint('   message type: ${message['type']}');

      await FirebaseFirestore.instance
          .collection('therapy_chats')
          .doc(chatId)
          .collection('messages')
          .add(message);

      debugPrint('✅ [DOCTOR] Message sent successfully');

      // Update chat metadata
      await FirebaseFirestore.instance
          .collection('therapy_chats')
          .doc(chatId)
          .set({
            'motherId': widget.motherId,
            'motherName': widget.motherName,
            'motherAvatarUrl': widget.motherAvatarUrl,
            'doctorId': doctorId,
            'doctorName': doctorName,
            'doctorAvatarUrl': doctorAvatarUrl,
            'lastMessage':
                text ?? (imageUrl != null ? '📷 Image' : '📄 Document'),
            'lastMessageTime': FieldValue.serverTimestamp(),
            'lastSenderId': doctorId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Send local notification to mother
      final messagePreview =
          text ?? (imageUrl != null ? '📷 Image' : '📄 Document');
      await LocalNotify.showNewMessage(
        senderName: doctorName,
        message: messagePreview,
      );

      log('✅ [LOCAL_NOTIF] Message notification shown to mother');

      if (text != null) {
        _textCtrl.clear();
      }
      setState(() => _isTyping = false);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        setState(() => _isSending = true);

        final file = File(image.path);
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${image.name}';

        final storageRef = FirebaseStorage.instance
            .ref()
            .child('therapy_chats')
            .child(chatId)
            .child('images')
            .child(fileName);

        final uploadTask = await storageRef.putFile(file);
        final downloadUrl = await uploadTask.ref.getDownloadURL();

        await _sendMessage(imageUrl: downloadUrl);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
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

        final storageRef = FirebaseStorage.instance
            .ref()
            .child('therapy_chats')
            .child(chatId)
            .child('documents')
            .child('${DateTime.now().millisecondsSinceEpoch}_$fileName');

        final uploadTask = await storageRef.putFile(file);
        final downloadUrl = await uploadTask.ref.getDownloadURL();

        await _sendMessage(documentUrl: downloadUrl, documentName: fileName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload document: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Widget _buildMessageBubble(Map<String, dynamic> messageData, bool isMine) {
    final text = messageData['text'] as String?;
    final imageUrl = messageData['imageUrl'] as String?;
    final documentUrl = messageData['documentUrl'] as String?;
    final documentName = messageData['documentName'] as String?;
    final type = messageData['type'] as String? ?? 'text';
    final timestamp = messageData['timestamp'] as Timestamp?;
    final timeStr = timestamp != null
        ? DateFormat('h:mm a').format(timestamp.toDate())
        : '';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: isMine
              ? PBMCTheme.primaryGradient
              : LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.05),
                  ],
                ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMine ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMine ? Radius.zero : const Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: (isMine ? PBMCTheme.motherPrimary : Colors.black)
                  .withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (type == 'image' && imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 200,
                      alignment: Alignment.center,
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              )
            else if (type == 'document' && documentUrl != null)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Iconsax.document_copy,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        documentName ?? 'Document',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )
            else if (text != null)
              Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11,
              ),
            ),
          ],
        ),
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
            CircleAvatar(
              radius: 20,
              backgroundColor: PBMCTheme.motherPrimary,
              backgroundImage: widget.motherAvatarUrl != null
                  ? NetworkImage(widget.motherAvatarUrl!)
                  : null,
              child: widget.motherAvatarUrl == null
                  ? const Icon(Iconsax.user, color: Colors.white, size: 20)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.motherName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Patient',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('therapy_chats')
                    .doc(chatId)
                    .collection('messages')
                    .orderBy('timestamp', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: PBMCTheme.motherPrimary,
                      ),
                    );
                  }

                  // 🐛 Debug: Log messages received
                  debugPrint(
                    '💬 [DOCTOR] Messages received: ${snapshot.data?.docs.length ?? 0}',
                  );
                  if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                    for (var doc in snapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      debugPrint(
                        '   📩 ${data['senderId']} -> ${data['receiverId']}: ${data['type']}',
                      );
                    }
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Iconsax.message_copy,
                            size: 64,
                            color: Colors.white.withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start a conversation with ${widget.motherName}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  final messages = snapshot.data!.docs;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _scrollToBottom();
                  });

                  return ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message =
                          messages[index].data() as Map<String, dynamic>;
                      final isMine = message['senderId'] == doctorId;
                      return _buildMessageBubble(message, isMine);
                    },
                  );
                },
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: PBMCTheme.motherDark,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
              child: SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Iconsax.gallery_copy,
                        color: PBMCTheme.motherPrimary,
                      ),
                      onPressed: _isSending ? null : _pickAndSendImage,
                    ),
                    IconButton(
                      icon: const Icon(
                        Iconsax.document_copy,
                        color: PBMCTheme.motherPrimary,
                      ),
                      onPressed: _isSending ? null : _pickAndSendDocument,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextField(
                          controller: _textCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (value) {
                            setState(() {
                              _isTyping = value.trim().isNotEmpty;
                            });
                          },
                          onSubmitted: (_) {
                            if (_textCtrl.text.trim().isNotEmpty) {
                              _sendMessage(text: _textCtrl.text.trim());
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        gradient: PBMCTheme.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: PBMCTheme.motherPrimary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: _isSending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Iconsax.send_1_copy,
                                color: Colors.white,
                              ),
                        onPressed: _isSending || !_isTyping
                            ? null
                            : () => _sendMessage(text: _textCtrl.text.trim()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
