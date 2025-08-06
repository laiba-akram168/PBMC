
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class NutritionistNotificationScreen extends StatefulWidget {
  final String doctorId;

  const NutritionistNotificationScreen({super.key, required this.doctorId});

  @override
  State<NutritionistNotificationScreen> createState() => _NutritionistNotificationScreenState();
}

class _NutritionistNotificationScreenState extends State<NutritionistNotificationScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: widget.doctorId)
          .orderBy('timestamp', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => doc.data()).toList();
      setState(() {
        _notifications = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading notifications: \$e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? const Center(child: Text("No notifications available."))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          final date = DateFormat.yMMMd().add_jm().format(notification['timestamp'].toDate());
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const Icon(Icons.notifications, color: Colors.blue),
              title: Text(notification['title'], style: TextStyle(color: PBMCTheme.textPrimary)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(notification['message'], style: TextStyle(color: PBMCTheme.textSecondary)),
                  Text(date, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
