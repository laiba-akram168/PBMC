import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/session_visibility_service.dart';
import 'package:pbmc/services/receipt_service.dart';
import '../../../utils/audio_calling.dart';
import '../../../utils/video_calling.dart';
import 'Dashboard.dart';
import 'TherapyChatScreen.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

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

  /// Join window: Can join 10 minutes before start, but only until session ends
  static const Duration kEarlyJoin = Duration(minutes: 10);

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

    // Query mother's appointments (including completed for prescription viewing)
    final q = FirebaseFirestore.instance
        .collection(kAppointmentsColl)
        .where('motherId', isEqualTo: uid)
        .where(
          'status',
          whereIn: ['scheduled', 'paid', 'rescheduled_pending', 'completed'],
        );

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

              // 🐛 Debug: Log all appointments with full details
              print(
                '📋 [MOTHER] Total appointments fetched: ${allDocs.length}',
              );
              print('📋 [MOTHER] Current user ID: $uid');
              print('📋 [MOTHER] Current time: $now');
              for (var doc in allDocs) {
                final data = doc.data() as Map<String, dynamic>;
                final startAt = data['startAt'] as Timestamp?;
                final status = data['status'];
                final slotLabel = data['slotLabel'];
                print('  📌 Appointment ${doc.id}:');
                print('     - startAt: ${startAt?.toDate()}');
                print('     - status: $status');
                print('     - slotLabel: $slotLabel');
                print('     - motherId: ${data['motherId']}');
                print('     - doctorName: ${data['doctorName']}');
              }

              // ⚠️ Auto-mark completed sessions (run in background)
              SessionVisibilityService.autoMarkCompletedSessions(
                userId: uid,
                isDoctor: false,
              ).catchError((e) => print('Error auto-marking sessions: $e'));

              // ✅ Filter appointments: Show upcoming and recently completed sessions
              var docs = allDocs.where((doc) {
                final m = doc.data() as Map<String, dynamic>;
                final startAt = m['startAt'] as Timestamp?;
                final status = (m['status'] ?? '').toString();
                final hasPrescription = m['prescriptionUploaded'] == true;

                // Hide cancelled appointments
                if (status == 'cancelled') return false;

                // Show completed sessions with prescriptions for viewing
                if (status == 'completed' && hasPrescription) {
                  // Keep showing for 7 days after completion
                  final completedAt = m['updatedAt'] as Timestamp?;
                  if (completedAt != null) {
                    final daysSinceCompleted = now
                        .difference(completedAt.toDate())
                        .inDays;
                    if (daysSinceCompleted > 7)
                      return false; // Hide after 7 days
                  }
                  return true;
                }

                // Hide completed without prescription after grace period
                if (status == 'completed') return false;

                // If no times set yet, show it (incomplete booking)
                if (startAt == null) return true;

                // Show upcoming or active sessions (ended sessions will be marked as completed)
                return true;
              }).toList();

              print(
                '📋 [MOTHER] After filtering - Upcoming sessions: ${docs.length}',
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
                    final doctorId = (m['doctorId'] ?? '').toString();
                    final doctorName = (m['doctorName'] ?? '').toString();
                    final doctorImg = (m['doctorImage'] ?? '').toString();
                    final slotLabel = (m['slotLabel'] ?? '').toString();
                    final methodRaw = (m['method'] ?? 'video')
                        .toString()
                        .toLowerCase();
                    final isVideo = methodRaw.contains('video');
                    final fee = ((m['fee'] ?? 0) as num).toDouble();
                    final roomId = (m['roomId'] ?? '').toString();
                    final status = (m['status'] ?? '').toString();
                    final isReschedulePending = status == 'rescheduled_pending';
                    final isCompleted = status == 'completed';
                    final hasPrescription = m['prescriptionUploaded'] == true;

                    // Get actual timestamps from Firestore, fallback to parsed slot label
                    final storedStartAt = m['startAt'] as Timestamp?;
                    final storedEndAt = m['endAt'] as Timestamp?;

                    // Derive next session time (UI roll for display if no stored times)
                    final parsed = _fromSlotLabel(slotLabel);
                    final DateTime? startAt =
                        storedStartAt?.toDate() ?? parsed.start;
                    final DateTime? endAt = storedEndAt?.toDate() ?? parsed.end;

                    // Joinability & countdown
                    bool canJoin = false;
                    Duration? timeUntilJoin;
                    if (startAt != null && endAt != null) {
                      final earliest = startAt.subtract(kEarlyJoin);
                      final latest = endAt; // Can only join until session ends
                      final now = DateTime.now();
                      if (now.isBefore(earliest)) {
                        // Too early - show countdown
                        timeUntilJoin = earliest.difference(now);
                      } else if (now.isAfter(earliest) &&
                          now.isBefore(latest)) {
                        // Within join window (10 min before to session end)
                        canJoin = roomId.isNotEmpty;
                      }
                      // After session ends: can't join
                    }

                    return _SessionCard(
                      apptId: apptId,
                      doctorId: doctorId,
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
                      isReschedulePending: isReschedulePending,
                      isCompleted: isCompleted,
                      hasPrescription: hasPrescription,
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
  final String doctorId;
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
  final bool isReschedulePending;
  final bool isCompleted;
  final bool hasPrescription;

  const _SessionCard({
    required this.apptId,
    required this.doctorId,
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
    required this.isReschedulePending,
    required this.isCompleted,
    required this.hasPrescription,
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
    // 🐛 Debug: Log join attempt
    debugPrint('🎥 [JOIN SESSION] Attempting to join session');
    debugPrint('   startAt: ${widget.startAt}');
    debugPrint('   endAt: ${widget.endAt}');
    debugPrint('   roomId: ${widget.roomId}');
    debugPrint('   canJoin: ${widget.canJoin}');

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
      debugPrint('❌ [JOIN SESSION] Failed: No startAt time');
      return;
    }

    final earliest = widget.startAt!.subtract(
      _UpcomingSessionScreenState.kEarlyJoin,
    );
    final latest =
        widget.endAt ?? widget.startAt!.add(const Duration(minutes: 30));
    final now = DateTime.now();

    debugPrint('   earliest join: $earliest');
    debugPrint('   latest join: $latest');
    debugPrint('   current time: $now');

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
      debugPrint(
        '❌ [JOIN SESSION] Failed: Too early (can join from $earliest)',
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
      debugPrint('❌ [JOIN SESSION] Failed: Window ended (latest was $latest)');
      return;
    }

    if (widget.roomId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Room ID not found. Please contact doctor or try booking again.',
          ),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      debugPrint('❌ [JOIN SESSION] Failed: Empty roomId');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('❌ [JOIN SESSION] Failed: User not authenticated');
      return;
    }

    // ✅ Prefer profile name over auth displayName
    final displayName = widget.motherDisplayName.isNotEmpty
        ? widget.motherDisplayName
        : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'Mother');

    debugPrint('✅ [JOIN SESSION] Joining call...');
    debugPrint('   roomId: ${widget.roomId}');
    debugPrint('   userId: ${user.uid}');
    debugPrint('   userName: $displayName');
    debugPrint('   isVideo: ${widget.isVideo}');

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
        color: PBMCTheme.motherPrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            spreadRadius: 2,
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
                          border: Border.all(color: Colors.white, width: 2),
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
                                color: Colors.white70,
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Rs ${widget.fee.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        if (widget.isCompleted) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green),
                            ),
                            child: const Text(
                              'Completed',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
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
                    // Hide join buttons for completed sessions
                    if (!widget.isCompleted) ...[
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
                              Text(
                                'Joining in',
                                style: TextStyle(
                                  color: Colors.orange[800],
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _fmtDuration(_remainingTime),
                                style: TextStyle(
                                  color: Colors.orange[900],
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
                                  ? PBMCTheme.motherPrimary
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
                  ],
                ),
                const SizedBox(height: 8),
                if (widget.startAt != null && !widget.isCompleted)
                  const Text(
                    'You can join 10 minutes before the session starts',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),

                // 🔄 Reschedule Pending Banner
                if (widget.isReschedulePending) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange, width: 1),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.schedule, color: Colors.orange, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Reschedule request pending doctor approval',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 🧾 Completed Session with Prescription
                if (widget.isCompleted && widget.hasPrescription) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _viewPrescription(context),
                      icon: const Icon(Icons.medical_services, size: 18),
                      label: const Text(
                        'View Prescription',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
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
                  const SizedBox(height: 8),
                  // Download Receipt Button for completed sessions
                  TextButton.icon(
                    onPressed: () => _downloadReceipt(context),
                    icon: const Icon(Icons.receipt_long, size: 16),
                    label: const Text(
                      'Download Receipt',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: PBMCTheme.motherPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ] else ...[
                  // 🧾 Download Receipt & Reschedule Buttons (for non-completed sessions)
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Reschedule Button
                      ElevatedButton.icon(
                        onPressed: () => _showRescheduleDialog(context),
                        icon: const Icon(Icons.schedule, size: 16),
                        label: const Text(
                          'Reschedule',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: PBMCTheme.motherPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      // Download Receipt Button
                      ElevatedButton.icon(
                        onPressed: () => _downloadReceipt(context),
                        icon: const Icon(Icons.receipt_long, size: 16),
                        label: const Text(
                          'Download Receipt',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: PBMCTheme.motherPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Chat Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TherapyChatScreen(
                              doctorId: widget.doctorId,
                              doctorName: widget.doctorName,
                              doctorAvatarUrl: widget.doctorImg.isNotEmpty
                                  ? widget.doctorImg
                                  : null,
                              appointmentId: widget.apptId,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Iconsax.message_copy, size: 16),
                      label: const Text(
                        'Message Doctor',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: PBMCTheme.motherPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _viewPrescription(BuildContext context) async {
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
            Text('Loading prescription...'),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    try {
      // Fetch prescription from Firestore subcollection
      final prescriptionsSnap = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.apptId)
          .collection('prescriptions')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (prescriptionsSnap.docs.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.info, color: Colors.white),
                  SizedBox(width: 12),
                  Text('No prescription found for this session'),
                ],
              ),
              backgroundColor: Colors.orange[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }
        return;
      }

      final prescription = prescriptionsSnap.docs.first.data();
      final downloadUrl = prescription['downloadUrl'] as String?;
      final notes = prescription['notes'] as String?;
      final fileName = prescription['fileName'] as String?;

      if (context.mounted) {
        // Show prescription details dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: PBMCTheme.motherCardLight,
            title: const Row(
              children: [
                Icon(Icons.medical_services, color: Colors.green),
                SizedBox(width: 8),
                Text('Prescription', style: TextStyle(color: Colors.white)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notes != null && notes.isNotEmpty) ...[
                    const Text(
                      'Doctor Notes:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        notes,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (downloadUrl != null && downloadUrl.isNotEmpty) ...[
                    const Text(
                      'Prescription File:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.green.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.file_present, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              fileName ?? 'Prescription file',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'No file attached to this prescription.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              if (downloadUrl != null && downloadUrl.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    // Open the prescription URL in browser/viewer
                    final uri = Uri.parse(downloadUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(
                                  Icons.open_in_new,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Opening prescription: ${fileName ?? 'file'}',
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: Colors.green[700],
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        );
                      }
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.error, color: Colors.white),
                              SizedBox(width: 12),
                              Text('Could not open prescription file'),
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
                  },
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Download'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Failed to load prescription: $e')),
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
        // Open the receipt file
        final result = await OpenFile.open(path);

        if (result.type == ResultType.done) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Receipt opened: ${path.split('/').last}'),
                  ),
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
          // File saved but couldn't open
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Receipt saved but could not open: ${result.message}',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange[700],
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }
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

  Future<void> _showRescheduleDialog(BuildContext context) async {
    final now = DateTime.now();
    final currentStart = widget.startAt;

    if (currentStart == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cannot reschedule: Invalid appointment time'),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    // Pick new date
    final newDate = await showDatePicker(
      context: context,
      initialDate: currentStart.isAfter(now)
          ? currentStart
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: PBMCTheme.motherPrimary,
              onPrimary: Colors.white,
              surface: PBMCTheme.motherCardLight,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: PBMCTheme.motherCardLight,
          ),
          child: child!,
        );
      },
    );

    if (newDate == null || !context.mounted) return;

    // Pick new time
    final newTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentStart),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: PBMCTheme.motherPrimary,
              onPrimary: Colors.white,
              surface: PBMCTheme.motherCardLight,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: PBMCTheme.motherCardLight,
          ),
          child: child!,
        );
      },
    );

    if (newTime == null || !context.mounted) return;

    // Combine date and time
    final newStartTime = DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      newTime.hour,
      newTime.minute,
    );

    // Validate that new time is in the future
    if (newStartTime.isBefore(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a future date and time'),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    // Calculate end time (assume 30-minute session or use existing duration)
    final currentEnd =
        widget.endAt ?? currentStart.add(const Duration(minutes: 30));
    final sessionDuration = currentEnd.difference(currentStart);
    final newEndTime = newStartTime.add(sessionDuration);

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PBMCTheme.motherCardLight,
        title: const Text(
          'Confirm Reschedule',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Current Time:',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            Text(
              DateFormat('EEE, MMM d, yyyy • h:mm a').format(currentStart),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'New Time:',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            Text(
              DateFormat('EEE, MMM d, yyyy • h:mm a').format(newStartTime),
              style: TextStyle(
                color: PBMCTheme.motherPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your doctor will be notified and needs to confirm this change.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.motherPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Reschedule'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text(
                'Rescheduling appointment...',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Update appointment in Firestore
      final db = FirebaseFirestore.instance;
      final apptRef = db.collection('appointments').doc(widget.apptId);

      // Get doctor ID from appointment
      final apptSnap = await apptRef.get();
      if (!apptSnap.exists) {
        throw Exception('Appointment not found');
      }

      final apptData = apptSnap.data() as Map<String, dynamic>;
      final doctorId = apptData['doctorId'] as String?;
      final doctorName = apptData['doctorName'] as String? ?? 'Doctor';

      if (doctorId == null) {
        throw Exception('Doctor ID not found');
      }

      // Create new slot label
      final weekdays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      final weekdayName = weekdays[newStartTime.weekday - 1];
      final startTimeStr = DateFormat('hh:mm a').format(newStartTime);
      final endTimeStr = DateFormat('hh:mm a').format(newEndTime);
      final newSlotLabel = '$weekdayName $startTimeStr – $endTimeStr';

      // Update appointment with reschedule data
      await apptRef.update({
        'startAt': Timestamp.fromDate(newStartTime),
        'endAt': Timestamp.fromDate(newEndTime),
        'slotLabel': newSlotLabel,
        'status': 'rescheduled_pending',
        'rescheduleHistory': FieldValue.arrayUnion([
          {
            'from': {
              'startAt': Timestamp.fromDate(currentStart),
              'endAt': Timestamp.fromDate(currentEnd),
            },
            'to': {
              'startAt': Timestamp.fromDate(newStartTime),
              'endAt': Timestamp.fromDate(newEndTime),
            },
            'requestedBy': 'mother',
            'requestedAt': FieldValue.serverTimestamp(),
            'status': 'pending',
          },
        ]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Send notification to doctor
      await db.collection('notifications').add({
        'toUser': doctorId,
        'title': 'Appointment Reschedule Request',
        'body':
            'A patient has requested to reschedule their appointment to ${DateFormat('MMM d, h:mm a').format(newStartTime)}',
        'type': 'reschedule_request',
        'appointmentId': widget.apptId,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Reschedule request sent to $doctorName')),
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
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Failed to reschedule: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 4),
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
