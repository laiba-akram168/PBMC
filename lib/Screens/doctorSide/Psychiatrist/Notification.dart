import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';

class PsychiatristNotificationScreen extends StatefulWidget {
  const PsychiatristNotificationScreen({super.key});

  @override
  State<PsychiatristNotificationScreen> createState() => _PsychiatristNotificationScreenState();
}

class _PsychiatristNotificationScreenState extends State<PsychiatristNotificationScreen> {
  final List<NotificationItem> _notifications = [
    NotificationItem(
      id: '1',
      type: 'session',
      title: 'New Therapy Request',
      message: 'Ayesha Khan has requested a video session',
      time: DateTime.now().subtract(const Duration(minutes: 15)),
      isRead: false,
    ),
    // More sample notifications...
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _markAllAsRead,
            child: const Text(
              'Mark All Read',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: _notifications.isEmpty
              ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_off,
              size: 48,
              color: PBMCTheme.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No notifications',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          return _buildNotificationCard(notification);
        },
      ),
    )
    );
  }

  Widget _buildNotificationCard(NotificationItem notification) {
    final timeFormat = DateFormat.jm();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: notification.isRead ? PBMCTheme.cardColor : PBMCTheme.primaryColor.withOpacity(0.05),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _handleNotificationTap(notification),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                  if (!notification.isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: PBMCTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                notification.message,
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _getNotificationIcon(notification.type),
                    size: 16,
                    color: PBMCTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    timeFormat.format(notification.time),
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  if (notification.type == 'session')
                    TextButton(
                      onPressed: () {
                        // Handle action
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(50, 30),
                      ),
                      child: Text(
                        'View',
                        style: TextStyle(
                          color: PBMCTheme.primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'session':
        return Icons.video_call;
      case 'payment':
        return Icons.payment;
      case 'system':
        return Icons.settings;
      default:
        return Icons.notifications;
    }
  }

  void _handleNotificationTap(NotificationItem notification) {
    if (!notification.isRead) {
      setState(() {
        notification.isRead = true;
      });
    }

    // Handle navigation based on notification type
    switch (notification.type) {
      case 'session':
        Navigator.pushNamed(context, '/therapy-requests');
        break;
      case 'payment':
        Navigator.pushNamed(context, '/earnings');
        break;
      default:
        break;
    }
  }

  void _markAllAsRead() {
    setState(() {
      for (var notification in _notifications) {
        notification.isRead = true;
      }
    });
  }
}

class NotificationItem {
  final String id;
  final String type;
  final String title;
  final String message;
  final DateTime time;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.time,
    this.isRead = false,
  });
}