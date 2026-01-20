import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:liquid_progress_indicator_v2/liquid_progress_indicator.dart'
    show LiquidCircularProgressIndicator;
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shimmer/shimmer.dart';
import 'Earning.dart';
import 'PatientScreen.dart';
import 'TherapyScreen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;
  late final AnimationController _waveController;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  String? _doctorId;
  StreamSubscription? _authSub;

  // Live header name
  Stream<String>? _doctorName$;

  // Quick tiles counts
  Stream<int>? _todayApptsCount$;
  Stream<int>? _pendingRequestsCount$;

  // Stats row
  Stream<int>? _patientsCount$;
  Stream<int>? _sessionsThisMonthCount$;
  Stream<num>? _earningsThisMonth$;

  // Recent feedback strip
  Stream<QuerySnapshot<Map<String, dynamic>>>? _recentRatings$;

  @override
  void initState() {
    super.initState();

    // Animations
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Future.delayed(const Duration(milliseconds: 300), () {
      _fadeController.forward();
      _scaleController.forward();
    });

    _authSub = _auth.authStateChanges().listen((user) {
      final uid = user?.uid;
      if (uid == null) return;
      setState(() => _doctorId = uid);
      _wireStreams(uid);
    });
  }

  void _wireStreams(String uid) {
    // Header name (psychiatrist -> Doctors fallback)
    _doctorName$ = _db
        .collection('psychiatrist')
        .doc(uid)
        .snapshots()
        .map((d) => (d.data()?['name'] as String?)?.trim())
        .asyncMap((name) async {
          if (name != null && name.isNotEmpty) return name;
          final fallback = await _db.collection('Doctors').doc(uid).get();
          return (fallback.data()?['name'] as String?) ?? 'Doctor';
        })
        .asBroadcastStream();

    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = startOfToday.add(const Duration(days: 1));

    _todayApptsCount$ = _db
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .where(
          'scheduledAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .where('scheduledAt', isLessThan: Timestamp.fromDate(endOfToday))
        .snapshots()
        .map(
          (snap) => snap.docs.where((d) {
            final status = (d.data()['status'] ?? '').toString().toLowerCase();
            return status != 'cancelled';
          }).length,
        )
        .asBroadcastStream();

    _pendingRequestsCount$ = _db
        .collection('therapy_requests')
        .where('doctorId', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => s.size)
        .asBroadcastStream();

    _patientsCount$ = _db
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .snapshots()
        .map((s) {
          final set = <String>{};
          for (final d in s.docs) {
            final mid = (d.data()['motherId'] ?? '').toString();
            if (mid.isNotEmpty) set.add(mid);
          }
          return set.length;
        })
        .asBroadcastStream();

    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfNextMonth = (now.month == 12)
        ? DateTime(now.year + 1, 1, 1)
        : DateTime(now.year, now.month + 1, 1);

    _sessionsThisMonthCount$ = _db
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .where(
          'scheduledAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .where('scheduledAt', isLessThan: Timestamp.fromDate(startOfNextMonth))
        .snapshots()
        .map(
          (s) => s.docs.where((d) {
            final status = (d.data()['status'] ?? '').toString().toLowerCase();
            return status == 'completed';
          }).length,
        )
        .asBroadcastStream();

    final paymentsQuery = _db
        .collection('payments-psychiatrist')
        .where('doctorId', isEqualTo: uid)
        .where('status', isEqualTo: 'settled')
        .where(
          'paidAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .where('paidAt', isLessThan: Timestamp.fromDate(startOfNextMonth));

    _earningsThisMonth$ = paymentsQuery.snapshots().asyncMap((s) async {
      if (s.docs.isNotEmpty) {
        num total = 0;
        for (final d in s.docs) {
          final amt = d.data()['amount'];
          if (amt is num) total += amt;
        }
        return total;
      }
      // Fallback: sum fees from completed appointments this month
      final appts = await _db
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .where(
            'scheduledAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
          )
          .where(
            'scheduledAt',
            isLessThan: Timestamp.fromDate(startOfNextMonth),
          )
          .get();

      num total = 0;
      for (final d in appts.docs) {
        final data = d.data();
        final status = (data['status'] ?? '').toString().toLowerCase();
        final fee = data['fee'];
        if (status == 'completed' && fee is num) total += fee;
      }
      return total;
    }).asBroadcastStream();

    // Recent feedback for the doctor (latest 10)
    _recentRatings$ = _db
        .collection('ratings')
        .where('doctorId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .withConverter<Map<String, dynamic>>(
          fromFirestore: (snap, _) => snap.data() ?? <String, dynamic>{},
          toFirestore: (data, _) => data,
        )
        .snapshots();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _waveController.dispose();
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: size.height * 0.05,
              pinned: true,
              backgroundColor: PBMCTheme.motherDark,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                title: StreamBuilder<String>(
                  stream: _doctorName$,
                  builder: (context, snap) {
                    final name = snap.data;
                    return Text(
                      name == null ? 'Dashboard' : 'Hi, ${_firstName(name)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    );
                  },
                ),
                background: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        PBMCTheme.motherPrimary,
                        PBMCTheme.motherPrimary.withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, child) {
                      return Stack(
                        children: [
                          Positioned(
                            top: 100,
                            left: -50,
                            child: Transform.scale(
                              scale: 1.5,
                              child: Opacity(
                                opacity: 0.2,
                                child: LiquidCircularProgressIndicator(
                                  value: _waveController.value,
                                  direction: Axis.vertical,
                                  backgroundColor: Colors.transparent,
                                  valueColor: AlwaysStoppedAnimation(
                                    Colors.white.withOpacity(0.5),
                                  ),
                                  center: const SizedBox(),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 50,
                            right: -30,
                            child: Transform.scale(
                              scale: 1.2,
                              child: Opacity(
                                opacity: 0.15,
                                child: LiquidCircularProgressIndicator(
                                  value: 1 - _waveController.value,
                                  direction: Axis.vertical,
                                  backgroundColor: Colors.transparent,
                                  valueColor: AlwaysStoppedAnimation(
                                    Colors.white.withOpacity(0.5),
                                  ),
                                  center: const SizedBox(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Iconsax.notification, color: Colors.white),
                  onPressed: () {},
                  tooltip: 'Notifications',
                ),
              ],
              automaticallyImplyLeading: false,
            ),

            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeHeader(),
                        const SizedBox(height: 24),

                        _buildStatsRow(),
                        const SizedBox(height: 24),

                        // Recent Feedback strip
                        _buildSectionTitle('Recent Feedback'),
                        const SizedBox(height: 12),
                        _buildRecentFeedbackStrip(),
                        const SizedBox(height: 24),

                        // Quick Access
                        _buildSectionTitle('Quick Access'),
                        const SizedBox(height: 16),

                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          childAspectRatio: 1,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          children: [
                            _buildAnimatedGridTile(
                              context,
                              title: 'Therapy Requests',
                              icon: Iconsax.task,
                              color: Colors.orangeAccent,
                              trailingCountStream: _pendingRequestsCount$,
                              onTap: () =>
                                  _push(context, const TherapyScreen()),
                            ),
                            _buildAnimatedGridTile(
                              context,
                              title: 'Patients',
                              icon: Iconsax.profile_2user,
                              color: Colors.greenAccent,
                              onTap: () =>
                                  _push(context, const PatientScreen()),
                            ),
                            _buildAnimatedGridTile(
                              context,
                              title: 'Earnings',
                              icon: Iconsax.wallet,
                              color: Colors.tealAccent,
                              onTap: () =>
                                  _push(context, const EarningScreen()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _scaleAnimation,
        child: FloatingActionButton(
          onPressed: () {},
          backgroundColor: PBMCTheme.motherPrimary,
          elevation: 4,
          child: const Icon(Iconsax.add, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildRecentFeedbackStrip() {
    if (_recentRatings$ == null) {
      return _feedbackSkeleton();
    }
    return SizedBox(
      height: 140,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _recentRatings$,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return _feedbackSkeleton();
          }
          final docs = snap.data?.docs ?? const [];
          if (docs.isEmpty) {
            return Container(
              color: Colors.transparent,
              height: 120,
              alignment: Alignment.centerLeft,
              child: Text(
                'No feedback yet',
                style: TextStyle(color: PBMCTheme.motherTextPrimary),
              ),
            );
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final m = docs[i].data();

              // Use motherId written by RatingScreen
              final motherId = (m['motherId'] ?? '').toString().trim();

              final rating = (m['rating'] is num)
                  ? (m['rating'] as num).toDouble()
                  : double.tryParse('${m['rating']}') ?? 0.0;

              final feedback = (m['feedback'] ?? '').toString();
              final createdAt = _asDateTime(m['createdAt']);

              return _RatingCard(
                motherId: motherId.isNotEmpty ? motherId : 'unknown',
                rating: rating.clamp(0.0, 5.0),
                feedback: feedback,
                when: createdAt,
              );
            },
          );
        },
      ),
    );
  }

  DateTime? _asDateTime(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  Widget _feedbackSkeleton() {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            width: 260,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome back,',
          style: TextStyle(
            fontSize: 16,
            color: Color.fromARGB(255, 44, 74, 62),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<String>(
          stream: _doctorName$,
          builder: (context, snap) => Text(
            snap.data ?? 'Doctor',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: PBMCTheme.motherTextPrimary,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          DateFormat('EEEE, MMMM d').format(DateTime.now()),
          style: const TextStyle(
            fontSize: 14,
            color: PBMCTheme.motherTextPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return SizedBox(
      height: 120,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _StatCard.live(
            title: 'Patients',
            icon: Iconsax.profile_2user,
            color: Colors.blueAccent,
            streamText: _patientsCount$?.map((n) => n.toString()),
          ),
          const SizedBox(width: 16),
          _StatCard.live(
            title: 'Sessions',
            icon: Iconsax.calendar,
            color: Colors.greenAccent,
            streamText: _sessionsThisMonthCount$?.map((n) => n.toString()),
          ),
          const SizedBox(width: 16),
          _StatCard.live(
            title: 'Earnings',
            icon: Iconsax.wallet_2,
            color: Colors.orangeAccent,
            streamText: _earningsThisMonth$?.map((n) => _formatCurrency(n)),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: PBMCTheme.motherTextPrimary,
        ),
      ),
    );
  }

  Widget _buildAnimatedGridTile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Stream<int>? trailingCountStream,
  }) {
    return AnimationConfiguration.staggeredGrid(
      position: 0,
      duration: const Duration(milliseconds: 500),
      columnCount: 2,
      child: ScaleAnimation(
        scale: 0.5,
        child: FadeInAnimation(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Ink(
                decoration: BoxDecoration(
                  color: PBMCTheme.motherPrimary,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: color, size: 24),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      trailingCountStream == null
                          ? const SizedBox(height: 8)
                          : StreamBuilder<int>(
                              stream: trailingCountStream,
                              builder: (_, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return Shimmer.fromColors(
                                    baseColor: Colors.grey[300]!,
                                    highlightColor: Colors.grey[100]!,
                                    child: Container(
                                      width: 30,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  );
                                }
                                final count = snapshot.data ?? 0;
                                return Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    count.toString(),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(0.0, 0.3);
          const end = Offset.zero;
          const curve = Curves.easeOutQuart;
          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
      ),
    );
  }

  String _firstName(String full) {
    final t = full.trim();
    if (t.isEmpty) return 'Doctor';
    final sp = t.split(RegExp(r'\s+'));
    return sp.first;
  }

  static String _formatCurrency(num n) {
    final v = n.toDouble();
    if (v >= 1000000) return 'Rs ${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return 'Rs ${(v / 1000).toStringAsFixed(1)}k';
    return 'Rs ${v.toStringAsFixed(0)}';
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? value;
  final Stream<String>? streamText;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  }) : streamText = null;

  const _StatCard.live({
    required this.title,
    required this.streamText,
    required this.icon,
    required this.color,
  }) : value = null;

  @override
  Widget build(BuildContext context) {
    Widget buildInner(String text) => Container(
      width: 150,
      decoration: BoxDecoration(
        color: PBMCTheme.motherPrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              text,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );

    if (value != null) return buildInner(value!);

    return StreamBuilder<String>(
      stream: streamText,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              width: 150,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const SizedBox(height: 84),
            ),
          );
        }
        return buildInner(snap.data ?? '0');
      },
    );
  }
}

class _RatingCard extends StatelessWidget {
  final String motherId;
  final double rating;
  final String feedback;
  final DateTime? when;

  const _RatingCard({
    required this.motherId,
    required this.rating,
    required this.feedback,
    required this.when,
  });

  Future<String> _resolveMotherName(BuildContext context) async {
    final db = FirebaseFirestore.instance;
    // Try mother-profiles/{uid}
    try {
      final p = await db.collection('mother-profiles').doc(motherId).get();
      final name = (p.data()?['name'] ?? p.data()?['fullName'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) return name;
    } catch (_) {}
    // Fallback: users/{uid}
    try {
      final u = await db.collection('users').doc(motherId).get();
      final name = (u.data()?['name'] ?? u.data()?['displayName'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) return name;
    } catch (_) {}
    return 'Mother';
  }

  @override
  Widget build(BuildContext context) {
    final dateText = when == null ? '' : DateFormat('d MMM').format(when!);

    return FutureBuilder<String>(
      future: _resolveMotherName(context),
      builder: (context, snap) {
        final motherName = snap.data ?? '';
        return Container(
          width: 260,
          decoration: BoxDecoration(
            color: PBMCTheme.motherCardLight,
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
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: avatar + name + date
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.12),
                    child: Text(
                      (motherName.isNotEmpty ? motherName[0] : 'M')
                          .toUpperCase(),
                      style: TextStyle(
                        color: PBMCTheme.motherTextPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      motherName.isNotEmpty ? motherName : 'Mother',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateText,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Stars
              Row(
                children: [
                  ...List.generate(5, (i) {
                    final filled = rating >= (i + 1) - 0.25;
                    final half = !filled && rating >= (i + 0.5);
                    return Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(
                        half
                            ? Icons.star_half_rounded
                            : (filled
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded),
                        size: 18,
                        color: Colors.amber[700],
                      ),
                    );
                  }),
                  const SizedBox(width: 6),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Feedback text
              Text(
                feedback.isEmpty ? '—' : feedback,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, height: 1.3),
              ),
            ],
          ),
        );
      },
    );
  }
}
