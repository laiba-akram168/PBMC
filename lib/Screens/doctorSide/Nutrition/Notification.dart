import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NutritionistNotificationScreen extends StatefulWidget {
  final String doctorId;
  const NutritionistNotificationScreen({super.key, required this.doctorId});

  @override
  State<NutritionistNotificationScreen> createState() => _NutritionistNotificationScreenState();
}

class _NutritionistNotificationScreenState extends State<NutritionistNotificationScreen> {
  final List<_ActivityItem> _items = [];
  late Set<String> _readItems = {};
  StreamSubscription? _reqSub;
  StreamSubscription? _revSub;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _attachListeners();
    _loadReadStatus();
  }

  void _attachListeners() {
    _reqSub?.cancel();
    _reqSub = FirebaseFirestore.instance
        .collection('recovery_requests')
        .where('nutritionistId', isEqualTo: widget.doctorId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((qs) {
      final list = qs.docs.map((d) {
        final m = d.data();
        return _ActivityItem(
          id: d.id,
          type: ActivityType.request,
          motherName: (m['motherName'] ?? 'Mother').toString(),
          status: (m['status'] ?? 'pending').toString(),
          when: (m['timestamp'] ?? m['requestDate']),
        );
      }).toList();
      _merge(list);
    });

    _revSub?.cancel();
    _revSub = FirebaseFirestore.instance
        .collection('plan_revisions')
        .where('nutritionistId', isEqualTo: widget.doctorId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((qs) {
      final list = qs.docs.map((d) {
        final m = d.data();
        return _ActivityItem(
          id: d.id,
          type: ActivityType.revision,
          motherName: (m['motherName'] ?? 'Mother').toString(),
          status: (m['status'] ?? 'pending').toString(),
          when: m['timestamp'],
        );
      }).toList();
      _merge(list);
    });
  }

  Future<void> _loadReadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _readItems = Set.from(prefs.getStringList('readNotifications_${widget.doctorId}') ?? []);
      _isLoading = false;
    });
  }

  Future<void> _markAsRead(String id) async {
    setState(() => _readItems.add(id));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('readNotifications_${widget.doctorId}', _readItems.toList());
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      _readItems.addAll(_items.map((item) => item.id));
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('readNotifications_${widget.doctorId}', _readItems.toList());
  }

  void _merge(List<_ActivityItem> incoming) {
    final combined = <_ActivityItem>[];
    final seenIds = <String>{};

    // Add existing items first
    for (final item in _items) {
      if (seenIds.add(item.id)) {
        combined.add(item);
      }
    }

    // Add new incoming items
    for (final item in incoming) {
      if (seenIds.add(item.id)) {
        combined.add(item);
      }
    }

    // Sort by timestamp (newest first)
    combined.sort((a, b) => b.millis.compareTo(a.millis));

    setState(() {
      _items
        ..clear()
        ..addAll(combined.take(50));
    });
  }

  @override
  void dispose() {
    _reqSub?.cancel();
    _revSub?.cancel();
    super.dispose();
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
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                'Mark All Read',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
        body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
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
              'No notifications yet',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: () async {
          setState(() => _isLoading = true);
          await _loadReadStatus();
        },
        backgroundColor: PBMCTheme.motherDark,
        color: PBMCTheme.motherPrimary,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _NotificationCard(
            item: _items[i],
            isRead: _readItems.contains(_items[i].id),
            onTap: () => _markAsRead(_items[i].id),
          ),
        ),
      ),
    )
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final _ActivityItem item;
  final bool isRead;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.item,
    required this.isRead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = item.type == ActivityType.revision ? Icons.edit : Icons.request_page;
    final circle = item.type == ActivityType.revision
        ? PBMCTheme.motherTextPrimary
        : PBMCTheme.motherPrimary;
    final statusColor = _statusColor(item.status);

    return GestureDetector(
      onTap: () {
        onTap();
        // Add navigation logic here if needed
      },
      child: Animate(
        effects: [FadeEffect(duration: 300.ms)],
        child: Container(
          decoration: BoxDecoration(
            color: isRead
                ? PBMCTheme.motherDark.withOpacity(0.5)
                : PBMCTheme.motherDark,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
            border: Border.all(
              color: isRead
                  ? Colors.transparent
                  : PBMCTheme.motherPrimary.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: circle.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: circle, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.motherName,
                            style: TextStyle(
                              color: PBMCTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.type == ActivityType.revision
                                ? 'Requested plan revision'
                                : 'Requested new recovery plan',
                            style: TextStyle(
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.status.toUpperCase(),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '• ${_timeAgo(item.millis)}',
                                style: TextStyle(
                                  color: PBMCTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: PBMCTheme.motherPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'completed':
        return PBMCTheme.successColor;
      case 'in-progress':
        return PBMCTheme.warningColor;
      case 'pending':
        return PBMCTheme.motherTextSecondary;
      case 'rejected':
        return PBMCTheme.errorColor;
      case 'accepted':
        return PBMCTheme.motherPrimary;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  String _timeAgo(int millis) {
    if (millis <= 0) return 'Just now';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

enum ActivityType { request, revision }

class _ActivityItem {
  final String id;
  final ActivityType type;
  final String motherName;
  final String status;
  final dynamic when;

  _ActivityItem({
    required this.id,
    required this.type,
    required this.motherName,
    required this.status,
    required this.when,
  });

  int get millis {
    try {
      if (when is Timestamp) return (when as Timestamp).millisecondsSinceEpoch;
      if (when is DateTime) return (when as DateTime).millisecondsSinceEpoch;
    } catch (_) {}
    return 0;
  }
}