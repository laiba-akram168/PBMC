import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  _NotificationScreenState createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> notifications = [
    {
      'id': '1',
      'title': 'Doctor Appointment',
      'subtitle': 'You have an appointment with Dr. Sarah at 3:00 PM today.',
      'icon': Icons.calendar_today,
      'color': Color(0xFF00BFA5), // Teal
      'time': DateTime.now().subtract(const Duration(minutes: 15)),
      'read': false,
    },
    {
      'id': '2',
      'title': 'Meal Delivery',
      'subtitle': 'Your postpartum meal package will arrive in 30 minutes.',
      'icon': Icons.local_shipping,
      'color': Color(0xFFFF7043), // Deep Orange
      'time': DateTime.now().subtract(const Duration(hours: 2)),
      'read': false,
    },
    {
      'id': '3',
      'title': 'Health Check-In',
      'subtitle': 'Time for your daily recovery log and wellness check.',
      'icon': Icons.health_and_safety,
      'color': Color(0xFFEC407A), // Pink
      'time': DateTime.now().subtract(const Duration(hours: 5)),
      'read': true,
    },
    {
      'id': '4',
      'title': 'New Article',
      'subtitle': 'Read our latest post on emotional recovery after birth.',
      'icon': Icons.article,
      'color': Color(0xFF42A5F5), // Blue
      'time': DateTime.now().subtract(const Duration(days: 1)),
      'read': true,
    },
    {
      'id': '5',
      'title': 'Support Group',
      'subtitle': '3 new messages in your postpartum community',
      'icon': Icons.forum,
      'color': Color(0xFFAB47BC), // Purple
      'time': DateTime.now().subtract(const Duration(days: 2)),
      'read': true,
    },
  ];

  void _markAsRead(String id) {
    setState(() {
      notifications = notifications.map((notif) {
        if (notif['id'] == id) {
          return {...notif, 'read': true};
        }
        return notif;
      }).toList();
    });
  }

  void _deleteNotification(String id) {
    setState(() {
      notifications.removeWhere((notif) => notif['id'] == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Notification removed'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.white,
          onPressed: () {
            // Implement undo logic
          },
        ),
      ),
    );
  }

  void _clearAll() {
    setState(() {
      notifications.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('All notifications cleared'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context, designSize: Size(360, 690));

    return Scaffold(

      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        automaticallyImplyLeading: false, // Remove back button
        actions: [
          if (notifications.isNotEmpty)
            TextButton(
              child: Text(
                'Clear All',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              onPressed: _clearAll,
            ),
        ],
      ),
        body: PBMCTheme.buildBackground(
      child:notifications.isEmpty
          ? _buildEmptyState()
          : _buildNotificationList(),
    )
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 60.sp,
            color: Colors.white.withOpacity(0.3),
          ),
          SizedBox(height: 16.h),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 18.sp,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'We\'ll notify you when something arrives',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList() {
    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemCount: notifications.length,
      separatorBuilder: (context, index) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final notif = notifications[index];
        final timeText = _formatNotificationTime(notif['time']);

        return Dismissible(
          key: Key(notif['id']),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: EdgeInsets.symmetric(vertical: 4.h),
            alignment: Alignment.centerRight,
            padding: EdgeInsets.only(right: 24.w),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(Icons.delete_outline, color: Colors.redAccent),
          ),
          onDismissed: (direction) => _deleteNotification(notif['id']),
          child: InkWell(
            onTap: () => _markAsRead(notif['id']),
            borderRadius: BorderRadius.circular(16.r),
            child: AnimatedContainer(
              duration: Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: notif['read']
                    ? Colors.white.withOpacity(0.05)
                    : PBMCTheme.primaryColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1.w,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon Container
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: notif['color'].withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          notif['icon'],
                          color: notif['color'],
                          size: 20.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),

                    // Notification Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notif['title'],
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                timeText,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.white.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            notif['subtitle'],
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.white.withOpacity(0.8),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Unread Indicator
                    if (!notif['read'])
                      Padding(
                        padding: EdgeInsets.only(left: 8.w),
                        child: Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatNotificationTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final notificationDate = DateTime(time.year, time.month, time.day);

    if (notificationDate.isAtSameMomentAs(today)) {
      return DateFormat('h:mm a').format(time);
    } else if (notificationDate.isAfter(today.subtract(Duration(days: 1)))) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM d').format(time);
    }
  }
}