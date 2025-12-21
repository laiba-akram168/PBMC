import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'Details.dart';
import 'TherapyRequest.dart';
import 'package:intl/intl.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with TickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;
  String _search = '';

  late AnimationController _fadeController;
  late AnimationController _searchController;
  late AnimationController _cardStaggerController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _searchAnimation;
  late Animation<double> _cardStaggerAnimation;

  final List<AnimationController> _cardControllers = [];
  final List<Animation<double>> _cardAnimations = [];

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOutCirc,
    );

    _searchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _searchAnimation =
        Tween<Offset>(begin: const Offset(0, -0.5), end: Offset.zero).animate(
          CurvedAnimation(parent: _searchController, curve: Curves.easeOutBack),
        );

    _cardStaggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _cardStaggerAnimation = CurvedAnimation(
      parent: _cardStaggerController,
      curve: Curves.easeInOut,
    );

    _fadeController.forward();
    _searchController.forward();
    _cardStaggerController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _searchController.dispose();
    _cardStaggerController.dispose();
    for (var c in _cardControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Explore Psychiatrists',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: PBMCTheme.buildBackground(
          child: Column(
            children: [
              SlideTransition(
                position: _searchAnimation,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search psychiatrist by name or hospital...',
                        hintStyle: const TextStyle(color: Colors.white70),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.white70,
                        ),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                      onChanged: (v) =>
                          setState(() => _search = v.trim().toLowerCase()),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _db.collection('Doctors').snapshots(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      );
                    }

                    final allDocs = snap.data?.docs ?? [];
                    final psychs = allDocs.where((d) {
                      final m = d.data() as Map<String, dynamic>;
                      final spec1 = (m['specialty'] ?? '').toString();
                      final spec2 = (m['speciality'] ?? '').toString();
                      final isPsych =
                          spec1 == 'Psychiatrist' || spec2 == 'Psychiatrist';
                      if (!isPsych) return false;
                      final text = '${m['name'] ?? ''} ${m['hospital'] ?? ''}'
                          .toLowerCase();
                      return text.contains(_search);
                    }).toList();

                    // Initialize card animations when data loads
                    if (_cardControllers.length != psychs.length) {
                      for (var c in _cardControllers) {
                        c.dispose();
                      }
                      _cardControllers.clear();
                      _cardAnimations.clear();

                      for (int i = 0; i < psychs.length; i++) {
                        final c = AnimationController(
                          vsync: this,
                          duration: const Duration(milliseconds: 500),
                        );
                        final a = Tween<double>(begin: 0, end: 1).animate(
                          CurvedAnimation(
                            parent: c,
                            curve: Interval(
                              i * 0.05,
                              1.0,
                              curve: Curves.easeOutBack,
                            ),
                          ),
                        );
                        _cardControllers.add(c);
                        _cardAnimations.add(a);
                        c.forward();
                      }
                    }

                    if (psychs.isEmpty) {
                      return const Center(
                        child: Text(
                          'No psychiatrists found.',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: psychs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, i) {
                        if (i >= _cardAnimations.length) {
                          return const SizedBox(); // Guard
                        }

                        return AnimatedBuilder(
                          animation: _cardAnimations[i],
                          builder: (context, child) {
                            final opacity = _cardAnimations[i].value.clamp(
                              0.0,
                              1.0,
                            );
                            return Transform.translate(
                              offset: Offset(0, 50 * (1 - opacity)),
                              child: Opacity(opacity: opacity, child: child),
                            );
                          },
                          child: _buildDoctorCard(psychs[i]),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoctorCard(DocumentSnapshot doc) {
    final dm = doc.data() as Map<String, dynamic>;
    final doctorId = doc.id;
    final doctorName = (dm['name'] ?? '') as String;
    final doctorHospital = (dm['hospital'] ?? '') as String;
    final imageUrl = _firstNonEmpty(dm, const [
      'imageUrl',
      'photoUrl',
      'photoURL',
      'profileImage',
      'profilePic',
      'avatar',
      'image',
    ]);

    return FutureBuilder<_PsychiatristJoin>(
      future: _loadPsychiatristJoin(doctorId, dm),
      builder: (context, joinSnap) {
        if (!joinSnap.hasData) {
          return _DoctorCardSkeleton(
            name: doctorName,
            hospital: doctorHospital,
            imageUrl: imageUrl,
          );
        }

        final j = joinSnap.data!;
        final fee = j.fee;
        final availability = j.availability;
        final doctorImage = imageUrl.isNotEmpty ? imageUrl : j.photoUrl;

        return _DoctorCard(
          doctorId: doctorId,
          doctorName: doctorName,
          doctorHospital: doctorHospital,
          doctorImage: doctorImage,
          fee: fee,
          availability: availability,
        );
      },
    );
  }

  Future<_PsychiatristJoin> _loadPsychiatristJoin(
    String doctorId,
    Map<String, dynamic> doctorsMap,
  ) async {
    final collNames = [
      'doctor-profiles',
      'psychiatrist',
      'Psychiatrist',
      'Psychiatrists',
      'psychiatrists',
    ];
    DocumentSnapshot? found;
    DocumentReference? foundRef;
    String foundInCollection = '';

    debugPrint(
      'DEBUG: Searching for doctor $doctorId in profile collections...',
    );

    for (final name in collNames) {
      final ref = FirebaseFirestore.instance.collection(name).doc(doctorId);
      final snap = await ref.get();
      debugPrint('DEBUG: Checking collection "$name" - exists: ${snap.exists}');
      if (snap.exists) {
        found = snap;
        foundRef = ref;
        foundInCollection = name;
        debugPrint('DEBUG: Found doctor in collection "$name"');
        break;
      }
    }

    if (found == null) {
      debugPrint('DEBUG: Doctor not found by ID, trying by doctorId field...');
      for (final name in collNames) {
        final q = await FirebaseFirestore.instance
            .collection(name)
            .where('doctorId', isEqualTo: doctorId)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty) {
          found = q.docs.first;
          foundRef = q.docs.first.reference;
          foundInCollection = name;
          debugPrint(
            'DEBUG: Found doctor by doctorId field in collection "$name"',
          );
          break;
        }
      }
    }

    if (found == null) {
      debugPrint(
        'DEBUG: Doctor $doctorId NOT FOUND in any psychiatrist collection',
      );
    }

    double fee = 0;
    Map<String, List<String>> availability = {};
    String photoUrl = '';

    if (found != null) {
      final m = found.data() as Map<String, dynamic>;
      debugPrint(
        'DEBUG: Doctor data from "$foundInCollection": ${m.keys.toList()}',
      );

      // Safely parse fee from different data types
      final feeRaw = m['fee'];
      if (feeRaw is num) {
        fee = feeRaw.toDouble();
      } else if (feeRaw is String) {
        fee = double.tryParse(feeRaw) ?? 0;
      }

      debugPrint(
        'DEBUG: Doctor $doctorId - Fee from psychiatrist: $fee (raw: $feeRaw)',
      );

      photoUrl = _firstNonEmpty(m, const [
        'photoUrl',
        'imageUrl',
        'photoURL',
        'profileImage',
        'profilePic',
        'avatar',
        'image',
      ]);

      debugPrint(
        'DEBUG: Doctor $doctorId - PhotoUrl from psychiatrist collection: $photoUrl',
      );

      final candidates = [
        m['availability'],
        m['timeSlots'],
        m['availableSlots'],
        m['schedule'],
        m['schedules'],
        m['days'],
        m['available'],
      ];
      for (final c in candidates) {
        availability = _extractAvailability(c);
        if (availability.isNotEmpty) {
          debugPrint(
            'DEBUG: Doctor $doctorId - Availability found: ${availability.keys.length} days',
          );
          break;
        }
      }

      if (availability.isEmpty && foundRef != null) {
        final sub = await foundRef!.collection('availability').get();
        if (sub.docs.isNotEmpty) {
          final agg = <String, List<String>>{};
          for (final d in sub.docs) {
            final mm = d.data();
            final day = (mm['day'] ?? '').toString();
            final times = _normalizeSlots(
              mm['slots'] ??
                  mm['times'] ??
                  mm['available'] ??
                  mm['hours'] ??
                  mm['timeSlots'],
            );
            if (day.isNotEmpty && times.isNotEmpty) {
              agg[day] = times;
            }
          }
          availability = agg;
        }
      }
    }

    // Fallback to Doctors collection for missing data
    if (fee == 0) {
      final feeRaw = doctorsMap['fee'];
      if (feeRaw is num) {
        fee = feeRaw.toDouble();
      } else if (feeRaw is String) {
        fee = double.tryParse(feeRaw) ?? 0;
      }
      if (fee > 0) {
        debugPrint(
          'DEBUG: Doctor $doctorId - Fee from Doctors collection: $fee',
        );
      }
    }

    if (availability.isEmpty) {
      final fallback = _extractAvailability(
        doctorsMap['availability'] ?? doctorsMap['timeSlots'],
      );
      if (fallback.isNotEmpty) {
        availability = fallback;
        debugPrint(
          'DEBUG: Doctor $doctorId - Availability from Doctors collection: ${availability.keys.length} days',
        );
      }
    }

    if (photoUrl.isEmpty) {
      photoUrl = _firstNonEmpty(doctorsMap, const [
        'photoUrl',
        'imageUrl',
        'photoURL',
        'profileImage',
        'profilePic',
        'avatar',
        'image',
      ]);
      if (photoUrl.isNotEmpty) {
        debugPrint(
          'DEBUG: Doctor $doctorId - PhotoUrl from Doctors collection: $photoUrl',
        );
      }
    }

    debugPrint(
      'DEBUG: Doctor $doctorId - FINAL: fee=$fee, photoUrl=${photoUrl.isEmpty ? "EMPTY" : "present"}, availability=${availability.keys.length} days',
    );

    return _PsychiatristJoin(
      fee: fee,
      availability: availability,
      photoUrl: photoUrl,
    );
  }

  /// --- AVAILABILITY PARSING & FORMATTING ---

  Map<String, List<String>> _extractAvailability(dynamic raw) {
    final result = <String, List<String>>{};
    if (raw == null) return result;

    if (raw is List) {
      // e.g., [{day:'Thursday', slots:[{start:{...}, end:{...}}]}]
      if (raw.isNotEmpty && raw.first is String) {
        result['Today'] = raw.cast<String>().map(_cleanTimeString).toList();
        return result;
      }
      for (final e in raw) {
        if (e is Map<String, dynamic>) {
          final day = (e['day'] ?? '').toString();
          final slotsRaw =
              e['timeSlots'] ??
              e['slots'] ??
              e['times'] ??
              e['available'] ??
              e['hours'];
          final times = _normalizeSlots(slotsRaw);
          if (day.isNotEmpty && times.isNotEmpty) {
            result[day] = times;
          }
        }
      }
      return result;
    }

    if (raw is Map) {
      // e.g., { Thursday: [{start: {...}, end: {...}}], Sunday: [...] }
      for (final entry in raw.entries) {
        final day = entry.key.toString();
        final times = _normalizeSlots(entry.value);
        if (times.isNotEmpty) result[day] = times;
      }
      return result;
    }

    return result;
  }

  List<String> _normalizeSlots(dynamic slotsRaw) {
    final out = <String>[];
    if (slotsRaw == null) return out;

    if (slotsRaw is List) {
      for (final s in slotsRaw) {
        if (s is String) {
          out.add(_cleanTimeString(s));
        } else if (s is Map<String, dynamic>) {
          // single time stored directly as map: {period:'AM', h:9, m:0}
          if (_looksLikeTimeMap(s)) {
            out.add(_fmtTime(s));
            continue;
          }
          // map with {time: ..., slot: ...}
          if (s.containsKey('time') || s.containsKey('slot')) {
            out.add(_fmtTime(s['time'] ?? s['slot']));
            continue;
          }
          // range: {start: {...}, end: {...}} or {from: ..., to: ...}
          final start = s['start'] ?? s['from'];
          final end = s['end'] ?? s['to'];
          if (start != null && end != null) {
            out.add(_fmtRange(start, end));
          } else if (start != null) {
            out.add(_fmtTime(start));
          } else if (end != null) {
            out.add(_fmtTime(end));
          }
        } else if (s is Timestamp) {
          out.add(_fmtTime(s));
        }
      }
    } else if (slotsRaw is Map) {
      // nested map structures
      for (final e in slotsRaw.entries) {
        out.addAll(_normalizeSlots(e.value));
      }
    } else if (slotsRaw is Timestamp) {
      out.add(_fmtTime(slotsRaw));
    } else if (slotsRaw is String) {
      out.add(_cleanTimeString(slotsRaw));
    }
    return out;
  }

  bool _looksLikeTimeMap(Map<String, dynamic> m) {
    return m.containsKey('h') ||
        m.containsKey('hour') ||
        m.containsKey('hours') ||
        m.containsKey('m') ||
        m.containsKey('minute') ||
        m.containsKey('minutes') ||
        m.containsKey('period') ||
        m.containsKey('ampm');
  }

  // Formats one time value (String/Map/Timestamp) to "hh:mm AM/PM"
  String _fmtTime(dynamic v) {
    if (v == null) return '';

    // If already a readable string like "9:00 AM"
    if (v is String) return _cleanTimeString(v);

    // Firestore Timestamp
    if (v is Timestamp) {
      final dt = v.toDate();
      final h12 = (dt.hour % 12 == 0) ? 12 : (dt.hour % 12);
      final mm = dt.minute.toString().padLeft(2, '0');
      final p = dt.hour >= 12 ? 'PM' : 'AM';
      return '${h12.toString().padLeft(2, '0')}:$mm $p';
    }

    // Map like {period: AM, h: 9, m: 0} or {ampm: PM, hour: 13, minute: 30}
    if (v is Map) {
      var h = v['h'] ?? v['hour'] ?? v['hours'] ?? v['H'] ?? 0;
      var m = v['m'] ?? v['min'] ?? v['minute'] ?? v['minutes'] ?? 0;

      // normalize numbers
      if (h is String) h = int.tryParse(h) ?? 0;
      if (m is String) m = int.tryParse(m) ?? 0;

      String p = (v['period'] ?? v['ampm'] ?? '')
          .toString()
          .toUpperCase()
          .trim();

      if (p.isEmpty) {
        // infer AM/PM from 24h value
        if (h >= 12) {
          p = 'PM';
          h = (h == 12) ? 12 : h - 12;
        } else {
          p = 'AM';
          h = (h == 0) ? 12 : h;
        }
      } else {
        // ensure 12h display
        if (h == 0) h = 12;
        if (h > 12) h = h % 12;
      }

      final hh = h.toString().padLeft(2, '0');
      final mm = m.toString().padLeft(2, '0');
      return '$hh:$mm $p';
    }

    // Fallback
    return v.toString();
  }

  // Formats a range "start – end"
  String _fmtRange(dynamic start, dynamic end) {
    final s = _fmtTime(start);
    final e = _fmtTime(end);
    if (s.isEmpty) return e;
    if (e.isEmpty) return s;
    return '$s – $e';
  }

  // Cleans a time string; also normalizes ranges written as text
  String _cleanTimeString(String s) {
    final trimmed = s.trim().replaceAll(RegExp(r'\s{2,}'), ' ');

    // "9:00 AM to 10:00 AM" / "9:00 AM-10:00 AM"
    final rangeMatch = RegExp(
      r'^(\d{1,2}:\d{2}\s*[AP]M)\s*(to|-|–)\s*(\d{1,2}:\d{2}\s*[AP]M)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (rangeMatch != null) {
      final start = rangeMatch.group(1)!;
      final end = rangeMatch.group(3)!;
      return '${_forcePad(start)} – ${_forcePad(end)}';
    }

    // single time "9:00 AM" -> "09:00 AM"
    final timeMatch = RegExp(
      r'^\d{1,2}:\d{2}\s*[AP]M$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (timeMatch != null) return _forcePad(trimmed.toUpperCase());

    return trimmed;
  }

  String _forcePad(String t) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})\s*([AP]M)$').firstMatch(t.trim());
    if (m == null) return t;
    final h = int.parse(m.group(1)!);
    final hh = h.toString().padLeft(2, '0');
    final mm = m.group(2)!;
    final p = m.group(3)!;
    return '$hh:$mm $p';
  }

  String _firstNonEmpty(Map m, List<String> keys) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }
}

/// MODEL
class _PsychiatristJoin {
  final double fee;
  final Map<String, List<String>> availability;
  final String photoUrl;
  _PsychiatristJoin({
    required this.fee,
    required this.availability,
    required this.photoUrl,
  });
}

/// UI

class _DoctorCardSkeleton extends StatelessWidget {
  final String name;
  final String hospital;
  final String imageUrl;
  const _DoctorCardSkeleton({
    required this.name,
    required this.hospital,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  foregroundImage: imageUrl.isNotEmpty
                      ? NetworkImage(imageUrl)
                      : null,
                  child: const Icon(Icons.person),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(hospital.isNotEmpty ? hospital : 'Psychiatrist'),
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(minHeight: 6),
                    ],
                  ),
                ),
                const Icon(Icons.info_outline, color: Colors.black26),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Loading fee & availability...',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorCard extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final String doctorHospital;
  final String doctorImage;
  final double fee;
  final Map<String, List<String>> availability;

  const _DoctorCard({
    required this.doctorId,
    required this.doctorName,
    required this.doctorHospital,
    required this.doctorImage,
    required this.fee,
    required this.availability,
  });

  @override
  State<_DoctorCard> createState() => _DoctorCardState();
}

class _DoctorCardState extends State<_DoctorCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _expandController;
  late Animation<double> _expandAnimation;
  String? selectedDay;
  String? selectedTime;
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  Future<List<String>> _getAvailableSlots(String day) async {
    final allSlots = widget.availability[day] ?? [];
    final now = DateTime.now();
    final doctorId = widget.doctorId;

    // Query booked slots for this doctor - only active bookings
    final booked = await FirebaseFirestore.instance
        .collection('therapy_requests')
        .where('doctorId', isEqualTo: doctorId)
        .where('status', whereIn: ['pending', 'accepted', 'paid', 'scheduled'])
        .get();

    final bookedSlots = booked.docs
        .map((d) => (d.data()['slotLabel'] ?? '').toString())
        .where((label) => label.isNotEmpty)
        .toSet();

    // Only show slots that are not booked and not in the past
    return allSlots.where((slot) {
      final slotLabel = '$day $slot';

      // Check if this specific slot is booked
      if (bookedSlots.contains(slotLabel)) return false;

      // Parse time and check if in the past
      try {
        final slotTime = _parseSlotDateTime(day, slot);
        // Filter out past slots - only show future slots
        if (slotTime.isBefore(now)) {
          return false;
        }
      } catch (e) {
        // If parsing fails, show the slot anyway (better UX than hiding it)
        return true;
      }
      return true;
    }).toList();
  }

  DateTime _parseSlotDateTime(String day, String slot) {
    // Example: "Monday 09:00 AM" or "Monday 09:00 AM – 10:00 AM"
    final weekDays = {
      'monday': 1,
      'tuesday': 2,
      'wednesday': 3,
      'thursday': 4,
      'friday': 5,
      'saturday': 6,
      'sunday': 7,
    };
    final now = DateTime.now();
    final weekday = weekDays[day.toLowerCase()] ?? now.weekday;
    final today = DateTime(now.year, now.month, now.day);

    // Calculate days ahead - if it's today (0 days), keep as 0
    // If it's in the past this week, add 7 to get next week
    var daysAhead = (weekday - now.weekday) % 7;
    var base = today.add(Duration(days: daysAhead));

    // Extract time string - handle both single times and ranges
    final timeStr = slot.split('–').first.trim().split('-').first.trim();
    DateTime? slotDateTime;
    try {
      final time = DateFormat('h:mm a').parse(timeStr);
      slotDateTime = DateTime(
        base.year,
        base.month,
        base.day,
        time.hour,
        time.minute,
      );
      // If this slot is today but has already passed, roll to next week
      if (daysAhead == 0 && slotDateTime.isBefore(now)) {
        slotDateTime = slotDateTime.add(const Duration(days: 7));
      }
    } catch (e) {
      // If parsing fails, log error and use current time as fallback
      debugPrint(
        'FormatException: Failed to parse time from "$slot" ($timeStr): $e',
      );
      // Optionally, show a snackbar or error message to user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid time format: "$slot"'),
          backgroundColor: Colors.red,
        ),
      );
      slotDateTime = DateTime.now();
    }
    return slotDateTime!;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + (_expandAnimation.value * 0.02),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: PBMCTheme.primaryColor.withOpacity(0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Calendar date picker
                  Row(
                    children: [
                      const Text(
                        'Select date:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setState(() {
                              selectedDate = picked;
                              selectedDay = null;
                              selectedTime = null;
                            });
                          }
                        },
                        child: Text(
                          selectedDate == null
                              ? 'Choose Date'
                              : DateFormat(
                                  'EEE, MMM d, yyyy',
                                ).format(selectedDate!),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showDoctorDetailsSheet(
                      context,
                      doctorId: widget.doctorId,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Hero(
                          tag: 'doctor-avatar-${widget.doctorId}',
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: PBMCTheme.primaryColor,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: widget.doctorImage.isNotEmpty
                                  ? Image.network(
                                      widget.doctorImage,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.person,
                                        size: 30,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person,
                                      size: 30,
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.doctorHospital.isNotEmpty
                                    ? widget.doctorHospital
                                    : 'Psychiatrist',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 4),
                              // Doctor Rating
                              Row(
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: Colors.amber[700],
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    '4.5 rating',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Select day',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (widget.availability.isEmpty)
                    const Text(
                      'No availability found',
                      style: TextStyle(color: Colors.white),
                    )
                  else
                    Builder(
                      builder: (context) {
                        // Debug: Log available days
                        debugPrint(
                          'DEBUG: Available days: ${widget.availability.keys.toList()}',
                        );
                        debugPrint(
                          'DEBUG: Selected date: $selectedDate (weekday: ${selectedDate?.weekday})',
                        );

                        final weekDays = {
                          'monday': 1,
                          'tuesday': 2,
                          'wednesday': 3,
                          'thursday': 4,
                          'friday': 5,
                          'saturday': 6,
                          'sunday': 7,
                        };

                        final filteredDays = widget.availability.keys.where((
                          day,
                        ) {
                          if (selectedDate == null) return true;
                          // Case-insensitive matching
                          final dayNum = weekDays[day.toLowerCase()];
                          final matches = dayNum == selectedDate!.weekday;
                          debugPrint(
                            'DEBUG: Day "$day" (num: $dayNum) matches weekday ${selectedDate!.weekday}? $matches',
                          );
                          return matches;
                        }).toList();

                        debugPrint('DEBUG: Filtered days: $filteredDays');

                        if (filteredDays.isEmpty && selectedDate != null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'No availability for ${DateFormat('EEEE').format(selectedDate!)}',
                                style: const TextStyle(
                                  color: Colors.orangeAccent,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Available days: ${widget.availability.keys.join(", ")}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        }

                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: filteredDays.map((day) {
                            return ChoiceChip(
                              label: Text(day),
                              selected: selectedDay == day,
                              onSelected: (sel) {
                                setState(() {
                                  selectedDay = sel ? day : null;
                                  selectedTime = null;
                                  _expandController.forward(from: 0);
                                });
                              },
                              selectedColor: PBMCTheme.primaryColor,
                              labelStyle: TextStyle(
                                color: selectedDay == day
                                    ? Colors.white
                                    : Colors.purple,
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  FutureBuilder<List<String>>(
                    key: ValueKey('$selectedDay-$selectedDate'),
                    future: (selectedDay == null)
                        ? Future.value(const <String>[])
                        : _getAvailableSlots(selectedDay!),
                    builder: (context, snap) {
                      final timesForSelectedDay = snap.data ?? [];
                      // Optionally, filter slots by selectedDate if needed
                      if (selectedDay != null &&
                          timesForSelectedDay.isNotEmpty) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            const Text(
                              'Select time',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: timesForSelectedDay.map((timeSlot) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                      timeSlot,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: selectedTime == timeSlot
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                    selected: selectedTime == timeSlot,
                                    onSelected: (sel) {
                                      setState(() {
                                        selectedTime = sel ? timeSlot : null;
                                        _expandController.forward(from: 0);
                                      });
                                    },
                                    selectedColor: PBMCTheme.primaryColor,
                                    backgroundColor: Colors.white.withOpacity(
                                      0.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      }
                      if (selectedDay != null && timesForSelectedDay.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'No available slots for this day',
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }
                      return const SizedBox();
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed:
                          (selectedDay != null &&
                              selectedTime != null &&
                              selectedDate != null)
                          ? () {
                              final slotLabel =
                                  '${DateFormat('yyyy-MM-dd').format(selectedDate!)} $selectedDay $selectedTime';
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TherapyRequestScreen(
                                    doctorId: widget.doctorId,
                                    doctorName: widget.doctorName,
                                    doctorImage: widget.doctorImage,
                                    fee: widget.fee,
                                    slotLabel: slotLabel,
                                  ),
                                ),
                              );
                            }
                          : null,
                      child: const Text(
                        'Book Session',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
