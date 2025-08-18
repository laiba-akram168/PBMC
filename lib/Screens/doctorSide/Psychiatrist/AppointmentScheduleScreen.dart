import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pbmc/Screens/doctorSide/Psychiatrist/prescreptionUploadScreen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import '../../../utils/audio_calling.dart';
import '../../../utils/video_calling.dart';

class AppointmentScheduleScreen extends StatelessWidget {
  const AppointmentScheduleScreen({super.key});

  static const int _defaultDurationMin = 45;

  /// Join window
  static const Duration kEarlyJoin = Duration(minutes: 10);
  static const Duration kLateJoin = Duration(hours: 2);

  /// Archival / housekeeping
  static const Duration kHistoryGrace = Duration(minutes: 5);
  static const String kAppointmentsColl = 'appointments';
  static const String kHistoryColl = 'session_history';
  static const String kMotherProfilesColl = 'mother-profiles';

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
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} • ${h.toString().padLeft(2, '0')}:$m $ampm';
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
        backgroundColor: color ?? PBMCTheme.primaryColor,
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

  ({DateTime? start, DateTime? end}) _fromSlotLabel(String label) {
    label = label.trim();
    if (label.isEmpty) return (start: null, end: null);

    final parts = label.split(RegExp(r'\s+'));
    if (parts.isEmpty) return (start: null, end: null);

    final dayStr = parts.first.toLowerCase();
    final weekday = _weekdayToInt[dayStr];
    if (weekday == null) return (start: null, end: null);

    final timeRange = label.substring(parts.first.length).trim();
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
    final baseToday = DateTime(now.year, now.month, now.day);
    final daysAhead = (weekday - now.weekday) % 7;
    var base = baseToday.add(Duration(days: daysAhead));

    var start = _combine(base, startStr);
    var end = endStr.isNotEmpty
        ? _combine(base, endStr)
        : start.add(const Duration(minutes: _defaultDurationMin));

    if (daysAhead == 0 && start.isBefore(now)) {
      start = start.add(const Duration(days: 7));
      end = end.add(const Duration(days: 7));
    }
    return (start: start, end: end);
  }

  /// Build a safe history payload from an appointment map
  Map<String, dynamic> _buildHistoryPayload({
    required String sourceId,
    required Map<String, dynamic> m,
    required DateTime? endAt,
  }) {
    return {
      ...m,
      'sourceAppointmentId': sourceId,
      'endedAt': endAt != null ? Timestamp.fromDate(endAt) : null,
      'migratedAt': FieldValue.serverTimestamp(),
      'finalStatus': (m['finalStatus'] ?? (m['status'] ?? 'completed')).toString(),
    };
  }

  /// Archive one appointment now (used after prescription upload)
  Future<void> _archiveAppointmentNow(String apptId, Map<String, dynamic> m) async {
    final slot = (m['slotLabel'] ?? '').toString();
    final parsed = _fromSlotLabel(slot);
    final startAt = parsed.start ?? _toLocal(m['startAt']) ?? _toLocal(m['scheduledAt']);
    DateTime? endAt = parsed.end;
    if (endAt == null && startAt != null) {
      final duration = _readDurationMin(m) ?? _defaultDurationMin;
      endAt = startAt.add(Duration(minutes: duration));
    }

    final histRef = FirebaseFirestore.instance.collection(kHistoryColl).doc();
    final apptRef = FirebaseFirestore.instance.collection(kAppointmentsColl).doc(apptId);

    final payload = _buildHistoryPayload(sourceId: apptId, m: m, endAt: endAt);

    final batch = FirebaseFirestore.instance.batch();
    batch.set(histRef, payload);
    batch.delete(apptRef);
    await batch.commit();
  }

  /// Housekeep: move ended or explicitly completed sessions to history
  Future<void> _housekeepToHistory(List<QueryDocumentSnapshot> docs) async {
    if (docs.isEmpty) return;
    final now = DateTime.now();

    final batch = FirebaseFirestore.instance.batch();
    int moves = 0;

    for (final d in docs) {
      final m = d.data() as Map<String, dynamic>? ?? {};
      if (m['migratedAt'] != null) continue;

      final status = (m['status'] ?? '').toString().toLowerCase();

      final slot = (m['slotLabel'] ?? '').toString();
      final parsed = _fromSlotLabel(slot);
      final startAt = parsed.start ?? _toLocal(m['startAt']) ?? _toLocal(m['scheduledAt']);
      DateTime? endAt = parsed.end;
      if (endAt == null && startAt != null) {
        final duration = _readDurationMin(m) ?? _defaultDurationMin;
        endAt = startAt.add(Duration(minutes: duration));
      }

      final bool ended = (endAt != null) && now.isAfter(endAt.add(kHistoryGrace));
      final bool explicitlyCompleted = status == 'completed';

      if (ended || explicitlyCompleted) {
        final histRef = FirebaseFirestore.instance.collection(kHistoryColl).doc();
        final payload = _buildHistoryPayload(sourceId: d.id, m: m, endAt: endAt);
        batch.set(histRef, payload);
        batch.delete(d.reference);
        moves++;
      }
    }

    if (moves > 0) {
      await batch.commit();
    }
  }

  /// Resolve mother display name from profile (fallback to stored name/“Patient”)
  Future<String> _resolveMotherName(String? motherId, String storedName) async {
    try {
      if (motherId == null || motherId.isEmpty) {
        return storedName.isNotEmpty ? storedName : 'Patient';
      }
      final snap = await FirebaseFirestore.instance
          .collection(kMotherProfilesColl)
          .doc(motherId)
          .get();

      final data = (snap.data() ?? <String, dynamic>{});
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

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.cardColor,
        body: PBMCTheme.buildBackground(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: Colors.white.withOpacity(0.8))
                    .animate()
                    .shake(duration: 600.ms),
                const SizedBox(height: 20),
                const Text('Please sign in as doctor',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
              ],
            ),
          ),
        ),
      );
    }

    final q = FirebaseFirestore.instance
        .collection(kAppointmentsColl)
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['scheduled', 'paid', 'completed']);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Upcoming Sessions',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
              letterSpacing: 0.5),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [PBMCTheme.cardColor, PBMCTheme.cardColor.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PBMCTheme.cardColor.withOpacity(0.9),
                PBMCTheme.cardColor.withOpacity(0.7),
                PBMCTheme.cardColor.withOpacity(0.5),
              ],
            ),
          ),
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
                          color: PBMCTheme.primaryColor,
                          strokeWidth: 3,
                        )
                            .animate(onPlay: (controller) => controller.repeat())
                            .rotate(duration: 1.seconds),
                        const SizedBox(height: 20),
                        Text(
                          'Loading appointments...',
                          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                        ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.2),
                      ],
                    ),
                  );
                }

                final docs = (snap.data?.docs ?? []).toList();
                scheduleMicrotask(() => _housekeepToHistory(docs));

                docs.sort((a, b) {
                  final am = a.data() as Map<String, dynamic>;
                  final bm = b.data() as Map<String, dynamic>;
                  final aslot = (am['slotLabel'] ?? '').toString();
                  final bslot = (bm['slotLabel'] ?? '').toString();

                  final aParsed = _fromSlotLabel(aslot).start ??
                      _toLocal(am['startAt']) ??
                      _toLocal(am['scheduledAt']) ??
                      DateTime(2100);
                  final bParsed = _fromSlotLabel(bslot).start ??
                      _toLocal(bm['startAt']) ??
                      _toLocal(bm['scheduledAt']) ??
                      DateTime(2100);
                  return aParsed.compareTo(bParsed);
                });

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today,
                            size: 60, color: Colors.white.withOpacity(0.5))
                            .animate()
                            .scale(duration: 1.seconds, curve: Curves.elasticOut)
                            .shimmer(delay: 1.seconds),
                        const SizedBox(height: 16),
                        Text('No upcoming sessions',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w500))
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: 0.2),
                        const SizedBox(height: 8),
                        Text('New appointments will appear here',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.7), fontSize: 14))
                            .animate()
                            .fadeIn(delay: 300.ms),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final m = doc.data() as Map<String, dynamic>;
                    final apptId = (m['id'] ?? doc.id).toString();
                    final storedMotherName = (m['motherName'] ?? '').toString();
                    final motherId = (m['motherId'] ?? '').toString();
                    final slot = (m['slotLabel'] ?? '').toString();
                    final method = (m['method'] ?? 'video').toString().toLowerCase();
                    final fee = ((m['fee'] ?? 0) as num).toDouble();
                    final isVideo = method.contains('video');
                    final roomId = (m['roomId'] ?? '').toString();

                    final parsed = _fromSlotLabel(slot);
                    DateTime? startAt =
                        parsed.start ?? _toLocal(m['startAt']) ?? _toLocal(m['scheduledAt']);
                    DateTime? endAt = parsed.end;
                    if (endAt == null && startAt != null) {
                      final duration = _readDurationMin(m) ?? _defaultDurationMin;
                      endAt = startAt.add(Duration(minutes: duration));
                    }

                    final now = DateTime.now();
                    final earliest = startAt?.subtract(kEarlyJoin);
                    final latest = (endAt ?? startAt)?.add(kLateJoin);
                    final formattedDate = _formatForUi(startAt, endAt);

                    Future<void> tryJoin() async {
                      final user = FirebaseAuth.instance.currentUser;
                      if (user == null) {
                        _toast(context, 'Please sign in as doctor', Colors.red[700]);
                        return;
                      }
                      if (startAt == null) {
                        _toast(context,
                            'This session has no valid time. Please contact support.',
                            Colors.red[700]);
                        return;
                      }
                      final now = DateTime.now();
                      if (earliest != null && now.isBefore(earliest)) {
                        _toast(
                            context,
                            'Too early. You can join starting at ${_fmtJoinTime(earliest)}',
                            Colors.orange[700]);
                        return;
                      }
                      if (latest != null && now.isAfter(latest)) {
                        _toast(
                            context,
                            'This session window has ended. Scheduled at ${_fmtJoinTime(startAt)}',
                            Colors.orange[700]);
                        return;
                      }
                      if (roomId.isEmpty) {
                        _toast(context,
                            'Room is not ready yet. Please try again shortly.',
                            Colors.orange[700]);
                        return;
                      }
                      final displayName =
                      (user.displayName?.trim().isNotEmpty == true)
                          ? user.displayName!.trim()
                          : 'Doctor';

                      if (isVideo) {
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

                    final canUploadPrescription = (endAt != null && endAt.isBefore(now));

                    // 🔎 Resolve mother name via FutureBuilder (profile → fallback)
                    return FutureBuilder<String>(
                      future: _resolveMotherName(motherId, storedMotherName),
                      builder: (context, snapName) {
                        final patient = (snapName.data ?? storedMotherName).isNotEmpty
                            ? (snapName.data ?? storedMotherName)
                            : 'Patient';

                        return Animate(
                          effects: [
                            FadeEffect(duration: 500.ms),
                            ScaleEffect(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), curve: Curves.easeOut),
                            SlideEffect(begin: const Offset(0, 0.1), end: const Offset(0, 0)),
                          ],
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Colors.white, Colors.white.withOpacity(0.95)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: PBMCTheme.primaryColor.withOpacity(0.15),
                                  blurRadius: 12,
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
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              patient,
                                              style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.2),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  PBMCTheme.primaryColor.withOpacity(0.2),
                                                  PBMCTheme.primaryColor.withOpacity(0.1),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              'Rs ${fee.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                color: PBMCTheme.primaryColor,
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
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isVideo
                                                  ? Colors.blue.withOpacity(0.1)
                                                  : Colors.green.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  isVideo ? Icons.videocam : Icons.mic,
                                                  size: 14,
                                                  color: isVideo ? Colors.blue : Colors.green,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  method.toUpperCase(),
                                                  style: TextStyle(
                                                    color: isVideo ? Colors.blue : Colors.green,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.access_time, size: 14, color: Colors.orange),
                                                const SizedBox(width: 4),
                                                Text(
                                                  slot,
                                                  style: const TextStyle(
                                                    color: Colors.orange,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (formattedDate.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          formattedDate,
                                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          // Call
                                          Expanded(
                                            child: AnimatedContainer(
                                              duration: 300.ms,
                                              child: ElevatedButton.icon(
                                                icon: Icon(isVideo ? Icons.videocam : Icons.call, size: 18),
                                                label: Text(isVideo ? 'Video Call' : 'Audio Call',
                                                    style: const TextStyle(fontSize: 12)),
                                                onPressed: (startAt == null || earliest == null || latest == null)
                                                    ? null
                                                    : () async => await tryJoin(),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: PBMCTheme.primaryColor,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                                  elevation: 2,
                                                ),
                                              ),
                                            ).animate(onPlay: (controller) {
                                              if ((startAt == null || earliest == null || latest == null)) {
                                                controller.repeat(reverse: true);
                                              }
                                            }).shimmer(
                                              duration: 2.seconds,
                                              color: (startAt == null || earliest == null || latest == null)
                                                  ? Colors.grey.withOpacity(0.3)
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(width: 8),

                                          // Prescription (after end) → upload then ARCHIVE immediately
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              icon: const Icon(Icons.upload_file, size: 18),
                                              label: const Text('Prescription', style: TextStyle(fontSize: 12)),
                                              onPressed: canUploadPrescription
                                                  ? () async {
                                                final uploaded = await Navigator.push<bool>(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => PrescriptionUploadScreen(
                                                      appointmentId: apptId,
                                                    ),
                                                  ),
                                                );
                                                if (uploaded == true) {
                                                  final snap = await FirebaseFirestore.instance
                                                      .collection(kAppointmentsColl)
                                                      .doc(apptId)
                                                      .get();
                                                  final data = (snap.data() ?? <String, dynamic>{})
                                                    ..['status'] = 'completed'
                                                    ..['prescriptionUploaded'] = true
                                                    ..['updatedAt'] = FieldValue.serverTimestamp();

                                                  await _archiveAppointmentNow(apptId, data);

                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(
                                                        content: Text('Session completed and moved to history'),
                                                        behavior: SnackBarBehavior.floating,
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius: BorderRadius.all(Radius.circular(8)),
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                }
                                              }
                                                  : null,
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: PBMCTheme.primaryColor,
                                                side: BorderSide(color: PBMCTheme.primaryColor),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),

                                          // Manual complete (fallback)
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: canUploadPrescription
                                                  ? () async {
                                                await FirebaseFirestore.instance
                                                    .collection(kAppointmentsColl)
                                                    .doc(apptId)
                                                    .update({
                                                  'status': 'completed',
                                                  'updatedAt': FieldValue.serverTimestamp(),
                                                });
                                                _toast(context, 'Marked as completed', Colors.green);
                                              }
                                                  : null,
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                canUploadPrescription ? Colors.green : Colors.grey,
                                                side: BorderSide(
                                                  color: canUploadPrescription ? Colors.green : Colors.grey,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                              child: const Text('Complete', style: TextStyle(fontSize: 12)),
                                            ),
                                          ),
                                        ],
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
      ),
    );
  }
}

/// ---- tiny helper for parsing 12h times safely ----
extension TimeOfDayExtension on TimeOfDay {
  static TimeOfDay? tryParse12h(String input) {
    final reg = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AP]M)\s*$', caseSensitive: false);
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
