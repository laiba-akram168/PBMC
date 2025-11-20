import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/session_visibility_service.dart';
import 'package:pbmc/services/receipt_service.dart';
import '../../../utils/audio_calling.dart';
import '../../../utils/video_calling.dart';
import 'Dashboard.dart';

class UpcomingSessionScreen extends StatefulWidget {
  const UpcomingSessionScreen({super.key});

  @override
  State<UpcomingSessionScreen> createState() => _UpcomingSessionScreenState();
}

class _UpcomingSessionScreenState extends State<UpcomingSessionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  /// Join window
  static const Duration kEarlyJoin = Duration(minutes: 10);
  static const Duration kLateJoin = Duration(hours: 2);

  /// Collections
  static const String kAppointmentsColl = 'appointments';
  static const String kMotherProfilesColl = 'mother-profiles';

  String _motherDisplayName = 'Mother';
  Future<void> _loadMotherDisplayName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      // try doc(uid)
      DocumentSnapshot<Map<String, dynamic>> snap = await FirebaseFirestore
          .instance
          .collection(kMotherProfilesColl)
          .doc(uid)
          .get();

      if (!snap.exists) {
        final q = await FirebaseFirestore.instance
            .collection(kMotherProfilesColl)
            .where('userId', isEqualTo: uid)
            .get();
        if (q.docs.isNotEmpty) {
          snap = q.docs.first;
        }
      }

      final data = (snap.data() ?? <String, dynamic>{});
      final candidates = <String?>[
        data['displayName']?.toString(),
        data['fullName']?.toString(),
        data['name']?.toString(),
        data['motherName']?.toString(),
        FirebaseAuth.instance.currentUser?.displayName,
      ].where((s) => s != null && s!.trim().isNotEmpty).toList();

      final best = candidates.isNotEmpty ? candidates.first!.trim() : 'Mother';
      if (mounted) setState(() => _motherDisplayName = best);
    } catch (_) {
      // keep fallback "Mother"
    }
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutQuart,
          ),
        );

    _animationController.forward();

    // 🔎 Load mother name once
    _loadMotherDisplayName();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  static const _weekdayToInt = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  /// Parse a slot label like "Friday 03:00 PM – 03:10 PM"
  /// If [rollIfPastToday] is true, a “today but already passed” slot rolls to next week (good for UI).
  ({DateTime? start, DateTime? end}) _fromSlotLabel(
    String label, {
    bool rollIfPastToday = true,
  }) {
    label = label.trim();
    if (label.isEmpty) return (start: null, end: null);

    final parts = label.split(RegExp(r'\s+'));
    if (parts.isEmpty) return (start: null, end: null);

    final dayStr = parts.first.toLowerCase();
    final weekday = _weekdayToInt[dayStr];
    if (weekday == null) return (start: null, end: null);

    final range = label
        .substring(parts.first.length)
        .trim(); // "09:00 AM – 09:30 AM"
    final sep = RegExp(r'(–|-|to)'); // en-dash, hyphen, or "to"
    final chunks = range
        .split(sep)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final startStr = chunks.isNotEmpty ? chunks[0] : '';
    final endStr = chunks.length > 1 ? chunks[1] : '';
    if (startStr.isEmpty) return (start: null, end: null);

    DateTime _combine(DateTime d, String timeStr) {
      final t = DateFormat('h:mm a').parse(timeStr);
      return DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }

    final now = DateTime.now();
    final baseToday = DateTime(now.year, now.month, now.day);
    final daysAhead = (weekday - now.weekday) % 7;
    var base = baseToday.add(Duration(days: daysAhead));

    var start = _combine(base, startStr);
    var end = endStr.isNotEmpty
        ? _combine(base, endStr)
        : start.add(const Duration(minutes: 30));

    // UI roll: only if requested
    if (rollIfPastToday && daysAhead == 0 && start.isBefore(now)) {
      start = start.add(const Duration(days: 7));
      end = end.add(const Duration(days: 7));
    }
    return (start: start, end: end);
  }

  String _fmt(DateTime dt) => DateFormat('d MMM, h:mm a').format(dt);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.cardColor,
        body: PBMCTheme.buildBackground(
          child: const Center(
            child: Text(
              'Please sign in to view your sessions',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ),
      );
    }

    final q = FirebaseFirestore.instance
        .collection(kAppointmentsColl)
        .where('motherId', isEqualTo: uid)
        .where('status', whereIn: ['scheduled', 'paid']);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Upcoming Sessions',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: StreamBuilder<QuerySnapshot>(
            stream: q.snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                );
              }

              final now = DateTime.now();
              final allDocs = (snap.data?.docs ?? []).toList();

              // ✅ Auto-mark completed sessions (run in background)
              SessionVisibilityService.autoMarkCompletedSessions(
                userId: uid,
                isDoctor: false,
              ).catchError((e) => print('Error auto-marking sessions: $e'));

              // ✅ Filter to show only upcoming sessions (haven't started yet)
              var docs = SessionVisibilityService.filterUpcomingSessions(
                allDocs,
              );

              // ✅ Sort by start time (earliest first)
              docs = SessionVisibilityService.sortByStartTime(
                docs,
                ascending: true,
              );

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 60,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No upcoming sessions',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Book a session with a psychiatrist to get started',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return SlideTransition(
                position: _slideAnimation,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) {
                    final m = docs[i].data() as Map<String, dynamic>;
                    final apptId = (m['id'] ?? docs[i].id).toString();
                    final doctorName = (m['doctorName'] ?? '').toString();
                    final doctorImg = (m['doctorImage'] ?? '').toString();
                    final slotLabel = (m['slotLabel'] ?? '').toString();
                    final methodRaw = (m['method'] ?? 'video')
                        .toString()
                        .toLowerCase();
                    final isVideo = methodRaw.contains('video');
                    final fee = ((m['fee'] ?? 0) as num).toDouble();
                    final roomId = (m['roomId'] ?? '').toString();

                    // Derive next session time (UI roll)
                    final parsed = _fromSlotLabel(slotLabel);
                    final DateTime? startAt = parsed.start;
                    final DateTime? endAt = parsed.end;

                    // Joinability & countdown
                    bool canJoin = false;
                    Duration? timeUntilJoin;
                    if (startAt != null) {
                      final earliest = startAt.subtract(kEarlyJoin);
                      final latest = (endAt ?? startAt).add(kLateJoin);
                      final now = DateTime.now();
                      if (now.isBefore(earliest)) {
                        timeUntilJoin = earliest.difference(now);
                      } else if (now.isBefore(latest)) {
                        canJoin = roomId.isNotEmpty;
                      }
                    }

                    return _SessionCard(
                      apptId: apptId,
                      doctorName: doctorName,
                      doctorImg: doctorImg,
                      startAt: startAt,
                      endAt: endAt,
                      slotLabel: slotLabel,
                      method: methodRaw,
                      isVideo: isVideo,
                      fee: fee,
                      canJoin: canJoin,
                      timeUntilJoin: timeUntilJoin,
                      roomId: roomId,
                      motherDisplayName: _motherDisplayName,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SessionCard extends StatefulWidget {
  final String apptId;
  final String doctorName;
  final String doctorImg;
  final DateTime? startAt;
  final DateTime? endAt;
  final String slotLabel;
  final String method;
  final bool isVideo;
  final double fee;
  final bool canJoin;
  final Duration? timeUntilJoin;
  final String roomId;
  final String motherDisplayName;

  const _SessionCard({
    required this.apptId,
    required this.doctorName,
    required this.doctorImg,
    required this.startAt,
    required this.endAt,
    required this.slotLabel,
    required this.method,
    required this.isVideo,
    required this.fee,
    required this.canJoin,
    required this.timeUntilJoin,
    required this.roomId,
    required this.motherDisplayName,
  });

  @override
  State<_SessionCard> createState() => _SessionCardState();
}

class _SessionCardState extends State<_SessionCard> {
  late Duration _remainingTime;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingTime = widget.timeUntilJoin ?? Duration.zero;
    if (_remainingTime.inSeconds > 0) _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        _remainingTime -= const Duration(seconds: 1);
        if (_remainingTime.inSeconds <= 0) {
          _remainingTime = Duration.zero;
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmtDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  Future<void> _joinSession(BuildContext context) async {
    if (widget.startAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'This session has no valid time. Please contact support.',
          ),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    final earliest = widget.startAt!.subtract(
      _UpcomingSessionScreenState.kEarlyJoin,
    );
    final latest = (widget.endAt ?? widget.startAt!).add(
      _UpcomingSessionScreenState.kLateJoin,
    );
    final now = DateTime.now();

    if (now.isBefore(earliest)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Too early. You can join starting at ${DateFormat('h:mm a').format(earliest)}',
          ),
          backgroundColor: Colors.orange[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    if (now.isAfter(latest)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'This session window has ended. Scheduled at ${DateFormat('d MMM, h:mm a').format(widget.startAt!)}',
          ),
          backgroundColor: Colors.orange[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    if (widget.roomId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Room is not ready yet. Please try again in a moment.',
          ),
          backgroundColor: Colors.orange[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ Prefer profile name over auth displayName
    final displayName = widget.motherDisplayName.isNotEmpty
        ? widget.motherDisplayName
        : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'Mother');

    if (widget.isVideo) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoCallingScreen(
            roomId: widget.roomId,
            userId: user.uid,
            userName: displayName,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AudioCallingScreen(
            roomId: widget.roomId,
            userId: user.uid,
            userName: displayName,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canJoinNow = widget.canJoin && _remainingTime.inSeconds == 0;
    final formattedDate = widget.startAt != null
        ? DateFormat('d MMM, h:mm a').format(widget.startAt!)
        : (widget.slotLabel.isNotEmpty ? widget.slotLabel : '-');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: canJoinNow ? () => _joinSession(context) : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Hero(
                      tag: 'doctor-avatar-${widget.apptId}',
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: PBMCTheme.primaryColor,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: widget.doctorImg.isNotEmpty
                              ? Image.network(
                                  widget.doctorImg,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.person,
                                    size: 28,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.person,
                                  size: 28,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.doctorName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                widget.isVideo ? Icons.videocam : Icons.mic,
                                size: 16,
                                color: PBMCTheme.primaryColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.method.replaceAll('_', ' '),
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Rs ${widget.fee.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: Colors.white24),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Session Time',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    if (_remainingTime.inSeconds > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Joining in',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _fmtDuration(_remainingTime),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Opacity(
                        opacity: canJoinNow ? 1.0 : 0.6,
                        child: ElevatedButton.icon(
                          onPressed: canJoinNow
                              ? () => _joinSession(context)
                              : null,
                          icon: Icon(
                            widget.isVideo ? Icons.videocam : Icons.call,
                            size: 20,
                          ),
                          label: Text(
                            widget.isVideo ? 'Join Video' : 'Join Audio',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: canJoinNow
                                ? PBMCTheme.primaryColor
                                : Colors.grey,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (widget.startAt != null)
                  Text(
                    'You can join 10 minutes before the session starts',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),

                // 🧾 Download Receipt Button
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _downloadReceipt(context),
                    icon: const Icon(Icons.receipt_long, size: 16),
                    label: const Text(
                      'Download Receipt',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: PBMCTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _downloadReceipt(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 12),
            Text('Generating receipt...'),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    final path = await ReceiptService.generateReceiptFromAppointment(
      widget.apptId,
    );

    if (context.mounted) {
      if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Receipt saved: ${path.split('/').last}')),
              ],
            ),
            backgroundColor: Colors.green[700],
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 12),
                Text('Failed to generate receipt'),
              ],
            ),
            backgroundColor: Colors.red[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }
}
