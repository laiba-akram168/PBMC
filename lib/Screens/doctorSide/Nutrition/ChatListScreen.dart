import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'ChatScreen.dart';

class NutritionistChatListScreen extends StatefulWidget {
  const NutritionistChatListScreen({super.key});

  @override
  State<NutritionistChatListScreen> createState() =>
      _NutritionistChatListScreenState();
}

class _NutritionistChatListScreenState
    extends State<NutritionistChatListScreen> {
  final String nutritionistId = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    // Debug logging
    debugPrint('👨‍⚕️ [NUTRITIONIST] Chat list initialized');
    debugPrint('👨‍⚕️ [NUTRITIONIST] My ID: $nutritionistId');
    debugPrint(
      '👨‍⚕️ [NUTRITIONIST] Querying: nutrition_chats where nutritionistId == $nutritionistId',
    );
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final dt = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inDays > 0) {
      if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return DateFormat('EEEE').format(dt);
      } else {
        return DateFormat('MMM d').format(dt);
      }
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Future<int> _getUnreadCount(String chatId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('nutrition_chats')
          .doc(chatId)
          .collection('messages')
          .where('receiverId', isEqualTo: nutritionistId)
          .where('read', isEqualTo: false)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  Future<Map<String, dynamic>?> _getMotherInfo(String motherId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          // Build full name from firstName and lastName
          final firstName = (data['firstName'] ?? '').toString().trim();
          final lastName = (data['lastName'] ?? '').toString().trim();
          final displayName = (data['displayName'] ?? '').toString().trim();
          final name = (data['name'] ?? '').toString().trim();

          String fullName = '';
          if (firstName.isNotEmpty || lastName.isNotEmpty) {
            fullName = [
              firstName,
              lastName,
            ].where((s) => s.isNotEmpty).join(' ');
          } else if (displayName.isNotEmpty) {
            fullName = displayName;
          } else if (name.isNotEmpty) {
            fullName = name;
          } else {
            fullName = 'Mother';
          }

          // Get profile picture URL
          final profilePicture =
              data['profilePicture'] ??
              data['profileImageUrl'] ??
              data['photoURL'] ??
              '';

          return {'name': fullName, 'profileImageUrl': profilePicture};
        }
      }
    } catch (e) {
      debugPrint('Error fetching mother info: $e');
    }
    return null;
  }

  Widget _buildChatItem(Map<String, dynamic> chatData, String chatId) {
    final motherId = chatData['motherId'] ?? '';
    final lastMessage = chatData['lastMessage'] ?? '';
    final lastMessageTime = chatData['lastMessageTime'] as Timestamp?;
    final lastSenderId = chatData['lastSenderId'] ?? '';

    return FutureBuilder<Map<String, dynamic>?>(
      future: _getMotherInfo(motherId),
      builder: (context, motherSnapshot) {
        final motherData = motherSnapshot.data;
        final motherName = motherData?['name'] ?? 'Unknown Mother';
        final motherAvatar = motherData?['profileImageUrl'];

        return FutureBuilder<int>(
          future: _getUnreadCount(chatId),
          builder: (context, unreadSnapshot) {
            final unreadCount = unreadSnapshot.data ?? 0;
            final isUnread = unreadCount > 0;

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                gradient: isUnread
                    ? LinearGradient(
                        colors: [
                          PBMCTheme.motherPrimary.withOpacity(0.1),
                          PBMCTheme.motherTextSecondary.withOpacity(0.05),
                        ],
                      )
                    : null,
                color: isUnread ? null : PBMCTheme.motherDark,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: isUnread
                      ? PBMCTheme.motherPrimary.withOpacity(0.3)
                      : PBMCTheme.dividerColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.3),
                      backgroundImage:
                          (motherAvatar != null && motherAvatar.isNotEmpty)
                          ? NetworkImage(motherAvatar)
                          : null,
                      child: (motherAvatar == null || motherAvatar.isEmpty)
                          ? Text(
                              motherName.isNotEmpty
                                  ? motherName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.motherPrimary,
                              ),
                            )
                          : null,
                    ),
                    if (isUnread)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: PBMCTheme.primaryGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: PBMCTheme.motherDark,
                              width: 2,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          child: Center(
                            child: Text(
                              unreadCount > 99 ? '99+' : unreadCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                title: Text(
                  motherName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                    color: PBMCTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      if (lastSenderId == nutritionistId)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.done_all,
                            size: 14,
                            color: PBMCTheme.textSecondary,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          lastMessage,
                          style: TextStyle(
                            fontSize: 14,
                            color: isUnread
                                ? PBMCTheme.textPrimary
                                : PBMCTheme.textSecondary,
                            fontWeight: isUnread
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(lastMessageTime),
                      style: TextStyle(
                        fontSize: 12,
                        color: isUnread
                            ? PBMCTheme.motherPrimary
                            : PBMCTheme.textSecondary,
                        fontWeight: isUnread
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NutritionistChatScreen(
                        motherId: motherId,
                        motherName: motherName,
                        motherAvatarUrl: motherAvatar,
                        chatId: chatId,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        title: const Text(
          'Messages',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: true,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('nutrition_chats')
              .where('nutritionistId', isEqualTo: nutritionistId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Iconsax.warning_2,
                      size: 60,
                      color: PBMCTheme.errorColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading chats',
                      style: TextStyle(
                        color: PBMCTheme.errorColor,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: PBMCTheme.motherPrimary),
              );
            }

            final chats = snapshot.data!.docs;

            // Debug logging
            debugPrint('👨‍⚕️ [NUTRITIONIST] Found ${chats.length} chats');
            for (var chat in chats) {
              final data = chat.data() as Map<String, dynamic>;
              debugPrint('  📋 Chat ID: ${chat.id}');
              debugPrint('  📋 Mother ID: ${data['motherId']}');
              debugPrint('  📋 Nutritionist ID: ${data['nutritionistId']}');
              debugPrint('  📋 Last Message: ${data['lastMessage']}');
            }

            // Sort chats by lastMessageTime in the app
            chats.sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aTime = aData['lastMessageTime'] as Timestamp?;
              final bTime = bData['lastMessageTime'] as Timestamp?;

              if (aTime == null && bTime == null) return 0;
              if (aTime == null) return 1;
              if (bTime == null) return -1;

              return bTime.compareTo(aTime); // Descending order
            });

            if (chats.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: PBMCTheme.motherPrimary.withOpacity(0.2),
                      ),
                      child: const Icon(
                        Iconsax.message,
                        size: 80,
                        color: PBMCTheme.motherPrimary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'No conversations yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: PBMCTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'When mothers message you about recovery plans,\ntheir conversations will appear here',
                      style: TextStyle(
                        fontSize: 14,
                        color: PBMCTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: chats.length,
              itemBuilder: (context, index) {
                final chat = chats[index].data() as Map<String, dynamic>;
                final chatId = chats[index].id;
                return _buildChatItem(chat, chatId);
              },
            );
          },
        ),
      ),
    );
  }
}
