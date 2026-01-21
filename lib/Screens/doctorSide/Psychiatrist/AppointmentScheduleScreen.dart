import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:pbmc/Screens/doctorSide/Psychiatrist/prescreptionUploadScreen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import '../../../utils/audio_calling.dart';
import '../../../utils/video_calling.dart';
import 'DoctorTherapyChatScreen.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class AppointmentScheduleScreen extends StatefulWidget {
  const AppointmentScheduleScreen({super.key});

  // Defaults / windows
  static const int _defaultDurationMin = 30;
  static const Duration kEarlyJoin = Duration(minutes: 10);
  static const Duration kLateJoin = Duration(
    minutes: 0,
  ); // Can only join until session ends
  static const Duration kHistoryGrace = Duration(minutes: 20);

  static const String kAppointmentsColl = 'appointments';
  static const String kMotherProfilesColl = 'mother-profiles';

  @override
  State<AppointmentScheduleScreen> createState() =>
      _AppointmentScheduleScreenState();
}

class _AppointmentScheduleScreenState extends State<AppointmentScheduleScreen> {
  // ------------ helpers ------------
  DateTime? _toLocal(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate().toLocal();
    if (v is DateTime) return v.toLocal();
    if (v is String) {
      try {
        return DateTime.parse(v).toLocal();
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String _fmtJoinTime(DateTime dt) {
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} • ${h12.toString().padLeft(2, '0')}:$m $ampm';
  }

  int? _readDurationMin(Map<String, dynamic> m) {
    final v = m['durationMin'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  String _formatForUi(DateTime? start, DateTime? end) {
    if (start == null) return '';
    final d = '${start.day}/${start.month}/${start.year}';
    String two(int x) => x.toString().padLeft(2, '0');
    final s = '${two(start.hour)}:${two(start.minute)}';
    if (end == null) return '$d at $s';
    final e = '${two(end.hour)}:${two(end.minute)}';
    return '$d • $s–$e';
  }

  void _toast(BuildContext context, String msg, Color? color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color ?? PBMCTheme.motherPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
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

  /// Parse a slot label like "2025-12-15 Monday 09:30 AM – 04:30 PM" or "Friday 03:00 PM – 03:10 PM"
  /// rollIfPastToday=false → do not roll same-day past time to next week (used for filtering).
  ({DateTime? start, DateTime? end}) _fromSlotLabel(
    String label, {
    bool rollIfPastToday = true,
  }) {
    label = label.trim();
    if (label.isEmpty) return (start: null, end: null);

    final parts = label.split(RegExp(r'\s+'));
    if (parts.isEmpty) return (start: null, end: null);

    // Try to parse actual date first (format: "2025-12-15 Monday 09:30 AM – 04:30 PM")
    DateTime? base;
    int startIdx = 0;
    bool hasActualDate = false;

    // Check if first part is a date (YYYY-MM-DD format)
    if (parts.isNotEmpty && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(parts[0])) {
      try {
        base = DateTime.parse(parts[0]);
        startIdx = 2; // Skip date and weekday
        hasActualDate = true;
      } catch (e) {
        // If parsing fails, fall back to weekday logic
      }
    }

    // Fall back to weekday-based calculation if no date found
    if (base == null) {
      final dayStr = parts.first.toLowerCase();
      final weekday = _weekdayToInt[dayStr];
      if (weekday == null) return (start: null, end: null);

      final now = DateTime.now();
      final daysAhead = (weekday - now.weekday) % 7;
      base = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: daysAhead));
      startIdx = 1; // Skip only weekday
    }

    // Extract time range from remaining parts
    final timeRange = parts.skip(startIdx).join(' ');
    final sep = RegExp(r'(–|-|to)');
    final chunks = timeRange
        .split(sep)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final startStr = chunks.isNotEmpty ? chunks[0] : '';
    final endStr = chunks.length > 1 ? chunks[1] : '';

    if (startStr.isEmpty) return (start: null, end: null);

    DateTime _combine(DateTime d, String timeStr) {
      final t = TimeOfDayExtension.tryParse12h(timeStr);
      if (t == null) return d;
      return DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }

    final now = DateTime.now();

    var start = _combine(base, startStr);
    var end = endStr.isNotEmpty
        ? _combine(base, endStr)
        : start.add(
            const Duration(
              minutes: AppointmentScheduleScreen._defaultDurationMin,
            ),
          );

    // UI-friendly roll to next week if "today" but in the past
    // Only apply if we used weekday-based parsing (not actual date)
    if (rollIfPastToday && !hasActualDate) {
      final daysAhead = base
          .difference(DateTime(now.year, now.month, now.day))
          .inDays;
      if (daysAhead == 0 && start.isBefore(now)) {
        start = start.add(const Duration(days: 7));
        end = end.add(const Duration(days: 7));
      }
    }

    // Defensive repair: if label produced an invalid range, fix with default duration
    if (!end.isAfter(start)) {
      end = start.add(
        const Duration(minutes: AppointmentScheduleScreen._defaultDurationMin),
      );
    }

    return (start: start, end: end);
  }

  Future<String> _resolveMotherName(String? motherId, String storedName) async {
    try {
      if (motherId == null || motherId.isEmpty) {
        return storedName.isNotEmpty ? storedName : 'Patient';
      }

      // First try mother-profiles collection
      var snap = await FirebaseFirestore.instance
          .collection(AppointmentScheduleScreen.kMotherProfilesColl)
          .doc(motherId)
          .get();

      var data = (snap.data() ?? <String, dynamic>{});

      // If not found in mother-profiles, try users collection
      if (!snap.exists || data.isEmpty) {
        snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(motherId)
            .get();
        data = (snap.data() ?? <String, dynamic>{});
      }

      final candidates = <String?>[
        data['name']?.toString(),
        data['fullName']?.toString(),
        data['motherName']?.toString(),
        data['displayName']?.toString(),
        storedName,
      ].where((s) => s != null && s!.trim().isNotEmpty).toList();

      return candidates.isNotEmpty ? candidates.first!.trim() : 'Patient';
    } catch (_) {
      return storedName.isNotEmpty ? storedName : 'Patient';
    }
  }

  // ------------ widget ------------
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.motherDark,
        body: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherSideGradient,
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.white.withOpacity(0.8),
                ).animate().shake(duration: 600.ms),
                const SizedBox(height: 20),
                const Text(
                  'Please sign in as doctor',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 🐛 TEMP DEBUG: Query ALL appointments without status filter
    final q = FirebaseFirestore.instance
        .collection(AppointmentScheduleScreen.kAppointmentsColl)
        .where('doctorId', isEqualTo: uid);
    // Temporarily removed: .where('status', whereIn: ['scheduled', 'paid', 'rescheduled_pending']);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Upcoming Sessions',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                PBMCTheme.motherDark,
                PBMCTheme.motherDark.withOpacity(0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: q.snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                            color: PBMCTheme.motherPrimary,
                            strokeWidth: 3,
                          )
                          .animate(onPlay: (c) => c.repeat())
                          .rotate(duration: 1.seconds),
                      const SizedBox(height: 20),
                      Text(
                        'Loading appointments...',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 14,
                        ),
                      ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.2),
                    ],
                  ),
                );
              }

              final all = (snap.data?.docs ?? []).toList();

              // 🐛 Debug: Log all appointments with detailed info
              final now = DateTime.now();
              print('📋 [DOCTOR] Total appointments fetched: ${all.length}');
              print('📋 [DOCTOR] Current time: $now');
              for (var doc in all) {
                final m = doc.data() as Map<String, dynamic>;
                final startAt = _toLocal(m['startAt']);
                final endAt = _toLocal(m['endAt']);
                final slot = (m['slotLabel'] ?? '').toString();
                final status = m['status'];
                print('  📌 Appointment ${doc.id}:');
                print('     - startAt: $startAt');
                print('     - endAt: $endAt');
                print('     - slotLabel: $slot');
                print('     - status: $status');
                print('     - motherId: ${m['motherId']}');
                print('     - motherName: ${m['motherName']}');
              }

              // Filter out ended sessions (use REAL scheduled time; do NOT roll)
              final activeDocs = all.where((doc) {
                final m = doc.data() as Map<String, dynamic>;
                final slot = (m['slotLabel'] ?? '').toString();

                // 1) Use stored times if present; else parse label (no roll)
                final parsedReal = _fromSlotLabel(slot, rollIfPastToday: false);
                DateTime? startAt =
                    _toLocal(m['startAt']) ??
                    _toLocal(m['scheduledAt']) ??
                    parsedReal.start;
                DateTime? endAt = _toLocal(m['endAt']) ?? parsedReal.end;

                // 2) Defensive repair: if endAt missing/bad, infer from duration from startAt
                final duration =
                    _readDurationMin(m) ??
                    AppointmentScheduleScreen._defaultDurationMin;
                if (startAt != null &&
                    (endAt == null || !endAt.isAfter(startAt))) {
                  endAt = startAt.add(Duration(minutes: duration));
                }

                // If still unknown, keep it (don’t hide)
                if (endAt == null) return true;

                final ended = now.isAfter(
                  endAt.add(AppointmentScheduleScreen.kHistoryGrace),
                );
                return !ended;
              }).toList();

              print(
                '📋 [DOCTOR] After filtering - Active docs: ${activeDocs.length}',
              );

              // Sort by upcoming start (UI-friendly roll for display)
              activeDocs.sort((a, b) {
                final am = a.data() as Map<String, dynamic>;
                final bm = b.data() as Map<String, dynamic>;
                final aslot = (am['slotLabel'] ?? '').toString();
                final bslot = (bm['slotLabel'] ?? '').toString();
                final aParsed = _fromSlotLabel(aslot).start;
                final bParsed = _fromSlotLabel(bslot).start;
                final aStart =
                    _toLocal(am['startAt']) ??
                    _toLocal(am['scheduledAt']) ??
                    aParsed ??
                    DateTime(2100);
                final bStart =
                    _toLocal(bm['startAt']) ??
                    _toLocal(bm['scheduledAt']) ??
                    bParsed ??
                    DateTime(2100);
                return aStart.compareTo(bStart);
              });

              if (activeDocs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                            Icons.calendar_today,
                            size: 60,
                            color: Colors.white.withOpacity(0.5),
                          )
                          .animate()
                          .scale(duration: 1.seconds, curve: Curves.elasticOut)
                          .shimmer(delay: 1.seconds),
                      const SizedBox(height: 16),
                      const Text(
                        'No upcoming sessions',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.2),
                      const SizedBox(height: 8),
                      Text(
                        'New appointments will appear here',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ).animate().fadeIn(delay: 300.ms),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: activeDocs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, i) {
                  final doc = activeDocs[i];
                  final m = doc.data() as Map<String, dynamic>;

                  final apptId = (m['id'] ?? doc.id).toString();
                  final storedMotherName = (m['motherName'] ?? '').toString();
                  final motherId = (m['motherId'] ?? '').toString();
                  final slot = (m['slotLabel'] ?? '').toString();
                  final method = (m['method'] ?? 'video')
                      .toString()
                      .toLowerCase();
                  final fee = ((m['fee'] ?? 0) as num).toDouble();
                  final isVideo = method.contains('video');
                  final roomId = (m['roomId'] ?? '').toString();
                  final status = (m['status'] ?? '').toString();
                  final isRescheduleRequest = status == 'rescheduled_pending';

                  // For UI display we can safely roll the parsed label
                  final parsed = _fromSlotLabel(slot);
                  DateTime? startAt =
                      _toLocal(m['startAt']) ??
                      _toLocal(m['scheduledAt']) ??
                      parsed.start;
                  DateTime? endAt = _toLocal(m['endAt']) ?? parsed.end;

                  // Defensive repair for UI as well
                  final duration =
                      _readDurationMin(m) ??
                      AppointmentScheduleScreen._defaultDurationMin;
                  if (startAt != null &&
                      (endAt == null || !endAt.isAfter(startAt))) {
                    endAt = startAt.add(Duration(minutes: duration));
                  }

                  final earliest = startAt?.subtract(
                    AppointmentScheduleScreen.kEarlyJoin,
                  );
                  final latest = endAt; // Can only join until session ends
                  final formattedDate = _formatForUi(startAt, endAt);

                  Future<void> tryJoin() async {
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) {
                      _toast(
                        context,
                        'Please sign in as doctor',
                        Colors.red[700],
                      );
                      return;
                    }
                    if (startAt == null) {
                      _toast(
                        context,
                        'This session has no valid time. Please contact support.',
                        Colors.red[700],
                      );
                      return;
                    }
                    final now = DateTime.now();
                    if (earliest != null && now.isBefore(earliest)) {
                      _toast(
                        context,
                        'Too early. You can join starting at ${_fmtJoinTime(earliest)}',
                        Colors.orange[700],
                      );
                      return;
                    }
                    if (latest != null && now.isAfter(latest)) {
                      _toast(
                        context,
                        'This session window has ended. Scheduled at ${_fmtJoinTime(startAt)}',
                        Colors.orange[700],
                      );
                      return;
                    }
                    if (roomId.isEmpty) {
                      _toast(
                        context,
                        'Room is not ready yet. Please try again shortly.',
                        Colors.orange[700],
                      );
                      return;
                    }
                    final displayName =
                        (user.displayName?.trim().isNotEmpty == true)
                        ? user.displayName!.trim()
                        : 'Doctor';

                    if (isVideo) {
                      // Navigate to video call
                      // ignore: use_build_context_synchronously
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VideoCallingScreen(
                            roomId: roomId,
                            userId: user.uid,
                            userName: displayName,
                          ),
                        ),
                      );
                    } else {
                      // Navigate to audio call
                      // ignore: use_build_context_synchronously
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AudioCallingScreen(
                            roomId: roomId,
                            userId: user.uid,
                            userName: displayName,
                          ),
                        ),
                      );
                    }
                  }

                  return FutureBuilder<String>(
                    future: _resolveMotherName(motherId, storedMotherName),
                    builder: (context, snapName) {
                      final patient =
                          (snapName.data ?? storedMotherName).isNotEmpty
                          ? (snapName.data ?? storedMotherName)
                          : 'Patient';

                      return Animate(
                        effects: const [
                          FadeEffect(duration: Duration(milliseconds: 500)),
                          ScaleEffect(
                            begin: Offset(0, 0.1),
                            end: Offset(1, 1),
                            curve: Curves.easeOut,
                          ),
                          SlideEffect(begin: Offset(0, 0.1), end: Offset(0, 0)),
                        ],
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: PBMCTheme.motherPrimary,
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
                              onTap: () {},
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            patient,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: PBMCTheme.motherPrimary
                                                .withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            'Rs ${fee.toStringAsFixed(0)}',
                                            style: TextStyle(
                                              color: PBMCTheme.motherPrimary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isVideo
                                                ? Colors.blue.withOpacity(0.1)
                                                : Colors.green.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isVideo
                                                    ? Icons.videocam
                                                    : Icons.mic,
                                                size: 14,
                                                color: isVideo
                                                    ? Colors.blue
                                                    : Colors.green,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                method.toUpperCase(),
                                                style: TextStyle(
                                                  color: isVideo
                                                      ? Colors.blue
                                                      : Colors.green,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withOpacity(
                                              0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 14,
                                                color: Colors.orange,
                                              ),
                                              SizedBox(width: 4),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            slot,
                                            style: const TextStyle(
                                              color: Colors.orange,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (formattedDate.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        formattedDate,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],

                                    // 🔄 Reschedule Request Banner
                                    if (isRescheduleRequest) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.orange,
                                            width: 1,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Row(
                                              children: [
                                                Icon(
                                                  Icons.schedule,
                                                  color: Colors.orange,
                                                  size: 16,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Reschedule Request',
                                                  style: TextStyle(
                                                    color: Colors.orange,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Patient has requested to reschedule to: $formattedDate',
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    icon: const Icon(
                                                      Icons.check,
                                                      size: 16,
                                                    ),
                                                    label: const Text(
                                                      'Accept',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                    onPressed: () async {
                                                      try {
                                                        await FirebaseFirestore
                                                            .instance
                                                            .collection(
                                                              AppointmentScheduleScreen
                                                                  .kAppointmentsColl,
                                                            )
                                                            .doc(apptId)
                                                            .update({
                                                              'status':
                                                                  'scheduled',
                                                              'rescheduleConfirmedAt':
                                                                  FieldValue.serverTimestamp(),
                                                              'updatedAt':
                                                                  FieldValue.serverTimestamp(),
                                                            });

                                                        // Notify mother
                                                        await FirebaseFirestore
                                                            .instance
                                                            .collection(
                                                              'notifications',
                                                            )
                                                            .add({
                                                              'toUser':
                                                                  motherId,
                                                              'title':
                                                                  'Reschedule Accepted',
                                                              'body':
                                                                  'Your doctor has accepted the reschedule request.',
                                                              'type':
                                                                  'reschedule_accepted',
                                                              'appointmentId':
                                                                  apptId,
                                                              'createdAt':
                                                                  FieldValue.serverTimestamp(),
                                                              'read': false,
                                                            });

                                                        if (context.mounted) {
                                                          _toast(
                                                            context,
                                                            'Reschedule accepted',
                                                            Colors.green,
                                                          );
                                                        }
                                                      } catch (e) {
                                                        if (context.mounted) {
                                                          _toast(
                                                            context,
                                                            'Error: ${e.toString()}',
                                                            Colors.red,
                                                          );
                                                        }
                                                      }
                                                    },
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor:
                                                          Colors.green,
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 8,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: OutlinedButton.icon(
                                                    icon: const Icon(
                                                      Icons.close,
                                                      size: 16,
                                                    ),
                                                    label: const Text(
                                                      'Decline',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                    onPressed: () async {
                                                      try {
                                                        // Revert to previous time (get from rescheduleHistory)
                                                        final history =
                                                            (m['rescheduleHistory']
                                                                as List?) ??
                                                            [];
                                                        if (history
                                                            .isNotEmpty) {
                                                          final lastRequest =
                                                              history.last
                                                                  as Map<
                                                                    String,
                                                                    dynamic
                                                                  >;
                                                          final from =
                                                              lastRequest['from']
                                                                  as Map<
                                                                    String,
                                                                    dynamic
                                                                  >?;
                                                          if (from != null) {
                                                            await FirebaseFirestore
                                                                .instance
                                                                .collection(
                                                                  AppointmentScheduleScreen
                                                                      .kAppointmentsColl,
                                                                )
                                                                .doc(apptId)
                                                                .update({
                                                                  'startAt':
                                                                      from['startAt'],
                                                                  'endAt':
                                                                      from['endAt'],
                                                                  'status':
                                                                      'scheduled',
                                                                  'rescheduleDeclinedAt':
                                                                      FieldValue.serverTimestamp(),
                                                                  'updatedAt':
                                                                      FieldValue.serverTimestamp(),
                                                                });

                                                            // Notify mother
                                                            await FirebaseFirestore
                                                                .instance
                                                                .collection(
                                                                  'notifications',
                                                                )
                                                                .add({
                                                                  'toUser':
                                                                      motherId,
                                                                  'title':
                                                                      'Reschedule Declined',
                                                                  'body':
                                                                      'Your doctor has declined the reschedule request. The appointment remains at the original time.',
                                                                  'type':
                                                                      'reschedule_declined',
                                                                  'appointmentId':
                                                                      apptId,
                                                                  'createdAt':
                                                                      FieldValue.serverTimestamp(),
                                                                  'read': false,
                                                                });

                                                            if (context
                                                                .mounted) {
                                                              _toast(
                                                                context,
                                                                'Reschedule declined',
                                                                Colors.orange,
                                                              );
                                                            }
                                                          }
                                                        }
                                                      } catch (e) {
                                                        if (context.mounted) {
                                                          _toast(
                                                            context,
                                                            'Error: ${e.toString()}',
                                                            Colors.red,
                                                          );
                                                        }
                                                      }
                                                    },
                                                    style: OutlinedButton.styleFrom(
                                                      foregroundColor:
                                                          Colors.red,
                                                      side: const BorderSide(
                                                        color: Colors.red,
                                                      ),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 8,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            icon: Icon(
                                              isVideo
                                                  ? Icons.videocam
                                                  : Icons.call,
                                              size: 18,
                                            ),
                                            label: Text(
                                              isVideo
                                                  ? 'Video Call'
                                                  : 'Audio Call',
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                            onPressed:
                                                (startAt == null ||
                                                    earliest == null ||
                                                    latest == null)
                                                ? null
                                                : () async => await tryJoin(),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  PBMCTheme.motherPrimary,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 10,
                                                  ),
                                              elevation: 2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            icon: const Icon(
                                              Iconsax.message_copy,
                                              size: 18,
                                              color: Colors.white,
                                            ),
                                            label: const Text(
                                              'Message',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.white,
                                              ),
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      DoctorTherapyChatScreen(
                                                        motherId: motherId,
                                                        motherName: patient,
                                                        appointmentId: apptId,
                                                      ),
                                                ),
                                              );
                                            },
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.white,
                                              side: BorderSide(
                                                color: Colors.white.withOpacity(
                                                  0.3,
                                                ),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 10,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(
                                          Icons.upload_file,
                                          size: 18,
                                          color: Color.fromARGB(
                                            255,
                                            247,
                                            247,
                                            247,
                                          ),
                                        ),
                                        label: const Text(
                                          'Upload Prescription',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white,
                                          ),
                                        ),
                                        onPressed: () async {
                                          final uploaded =
                                              await Navigator.push<bool>(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      PrescriptionUploadScreen(
                                                        appointmentId: apptId,
                                                      ),
                                                ),
                                              );
                                          if (uploaded == true) {
                                            await FirebaseFirestore.instance
                                                .collection(
                                                  AppointmentScheduleScreen
                                                      .kAppointmentsColl,
                                                )
                                                .doc(apptId)
                                                .update({
                                                  'status': 'completed',
                                                  'prescriptionUploaded': true,
                                                  'updatedAt':
                                                      FieldValue.serverTimestamp(),
                                                });
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Session marked completed',
                                                  ),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.all(
                                                          Radius.circular(8),
                                                        ),
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color.fromARGB(
                                            255,
                                            242,
                                            245,
                                            244,
                                          ),
                                          side: BorderSide(
                                            color: PBMCTheme.motherPrimary,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

/// ---- 12h time parser helper ----
extension TimeOfDayExtension on TimeOfDay {
  static TimeOfDay? tryParse12h(String input) {
    final reg = RegExp(
      r'^\s*(\d{1,2}):(\d{2})\s*([AP]M)\s*$',
      caseSensitive: false,
    );
    final m = reg.firstMatch(input);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    final ampm = m.group(3)!.toUpperCase();
    int hour = h % 12;
    if (ampm == 'PM') hour += 12;
    return TimeOfDay(hour: hour, minute: min);
  }
}
