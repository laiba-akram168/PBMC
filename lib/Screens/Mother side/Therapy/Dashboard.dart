import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'ExploreScreen.dart';
import 'Perscription.dart';
import 'Rating.dart';
import 'Request_List.dart';
import 'upcomingSession.dart';
import 'Notification.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MotherTherapyHomeScreen extends StatefulWidget {
  const MotherTherapyHomeScreen({super.key});

  @override
  State<MotherTherapyHomeScreen> createState() =>
      _MotherTherapyHomeScreenState();
}

class _MotherTherapyHomeScreenState extends State<MotherTherapyHomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: PBMCTheme.accentColor.withOpacity(0.9),
      ),
    );
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?>
  _latestCompletedAppt() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final col = FirebaseFirestore.instance.collection('appointments');
    try {
      final q = await col
          .where('motherId', isEqualTo: uid)
          .where('status', isEqualTo: 'completed')
          .orderBy('scheduledAt', descending: true)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) return q.docs.first;
    } on FirebaseException catch (e) {
      if (e.code != 'failed-precondition') rethrow;
      final q2 = await col
          .where('motherId', isEqualTo: uid)
          .where('status', isEqualTo: 'completed')
          .limit(20)
          .get();
      if (q2.docs.isEmpty) return null;
      q2.docs.sort((a, b) {
        final at = (a.data()['scheduledAt'] is Timestamp)
            ? (a.data()['scheduledAt'] as Timestamp).toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);
        final bt = (b.data()['scheduledAt'] is Timestamp)
            ? (b.data()['scheduledAt'] as Timestamp).toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      return q2.docs.first;
    }
    return null;
  }

  Future<void> _openLatestPrescription(BuildContext context) async {
    final doc = await _latestCompletedAppt();
    if (doc == null) {
      _toast(context, 'No completed appointments found.');
      return;
    }
    final apptId = doc.id;
    _push(context, PerscriptionScreen(appointmentId: apptId));
  }

  Future<void> _openRating(BuildContext context) async {
    final doc = await _latestCompletedAppt();
    if (doc == null) {
      _toast(context, 'No completed appointments to rate yet.');
      return;
    }
    final apptId = doc.id;
    final data = doc.data();
    final doctorName = (data['doctorName'] ?? '').toString();

    _push(
      context,
      RatingScreen(
        appointmentId: apptId,
        doctorNameHint: doctorName.isNotEmpty ? doctorName : 'Doctor',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <_QuickTile>[
      _QuickTile(
        title: 'Explore Psychiatrists',
        icon: Icons.search,
        color: PBMCTheme.motherPrimary,
        gradient: LinearGradient(
          colors: [PBMCTheme.motherSecondary, PBMCTheme.motherPrimary],
        ),
        onTap: () => _push(context, const ExploreScreen()),
      ),
      _QuickTile(
        title: 'Upcoming Sessions',
        icon: Icons.video_call,
        color: const Color(0xFF4BA869),
        gradient: const LinearGradient(
          colors: [Color(0xFF4BA869), Color(0xFF38C977)],
        ),
        onTap: () => _push(context, const UpcomingSessionScreen()),
      ),
      _QuickTile(
        title: 'Prescriptions',
        icon: Icons.receipt_long,
        color: const Color(0xFFDD4F8A),
        gradient: const LinearGradient(
          colors: [Color(0xFFDD4F8A), Color(0xFFFF6BA9)],
        ),
        onTap: () => _openLatestPrescription(context),
      ),
      _QuickTile(
        title: 'Alerts',
        icon: Icons.notifications,
        color: const Color(0xFF425E9A),
        gradient: const LinearGradient(
          colors: [Color(0xFF425E9A), Color(0xFF5A7DBD)],
        ),
        onTap: () => _push(context, const NotificationsScreen()),
      ),
      _QuickTile(
        title: 'Rate Sessions',
        icon: Icons.star,
        color: const Color(0xFFB39564),
        gradient: const LinearGradient(
          colors: [Color(0xFFB39564), Color(0xFFD4AF37)],
        ),
        onTap: () => _openRating(context),
      ),
      _QuickTile(
        title: 'Requests',
        icon: Icons.list,
        color: const Color(0xFF6F5792),
        gradient: const LinearGradient(
          colors: [Color(0xFF6F5792), Color(0xFF9370DB)],
        ),
        onTap: () => _push(context, const MyRequestsScreen()),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Therapy Dashboard',
          style: TextStyle(
            color: PBMCTheme.motherTextPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        backgroundColor: PBMCTheme.motherCardLight,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherCardGradient,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Mother Side Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: PBMCTheme.motherSideGradient,
            ),
          ),
          // Content
          FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _WelcomeHeader(),
                  const SizedBox(height: 24),
                  const _SectionHeader('Get Support'),
                  const SizedBox(height: 16),
                  _Grid(tiles: tiles),
                  const SizedBox(height: 24),
                  const _QuickStats(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    return PBMCTheme.glassCard(
      padding: const EdgeInsets.all(20),
      margin: EdgeInsets.zero,
      blur: 15,
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: PBMCTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: PBMCTheme.primaryColor.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(Icons.psychology, color: Colors.white, size: 30),
          ).animate().scale(delay: 200.ms).shake(delay: 500.ms),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back!',
                  style: TextStyle(
                    color: PBMCTheme.motherTextPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your mental health journey matters',
                  style: TextStyle(
                    color: PBMCTheme.motherTextPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.5);
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: [
                PBMCTheme.accentColor,
                PBMCTheme.accentColor.withOpacity(0.7),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: const TextStyle(
            color: PBMCTheme.motherTextPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ],
    ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.3);
  }
}

class _Grid extends StatelessWidget {
  final List<_QuickTile> tiles;
  const _Grid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      itemCount: tiles.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemBuilder: (_, i) => _TileCard(tile: tiles[i], index: i),
    );
  }
}

class _QuickStats extends StatelessWidget {
  const _QuickStats();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader('Your Progress'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                value: '12',
                label: 'Sessions Completed',
                icon: Icons.check_circle,
                color: Colors.green,
              ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.5),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                value: '4.8',
                label: 'Avg. Rating',
                icon: Icons.star,
                color: Colors.yellow,
              ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.5),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return PBMCTheme.glassCard(
      padding: const EdgeInsets.all(16),
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.3), color.withOpacity(0.15)],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTile {
  final String title;
  final IconData icon;
  final Color color;
  final Gradient gradient;
  final VoidCallback onTap;

  _QuickTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.onTap,
  });
}

class _TileCard extends StatefulWidget {
  final _QuickTile tile;
  final int index;

  const _TileCard({required this.tile, required this.index});

  @override
  State<_TileCard> createState() => _TileCardState();
}

class _TileCardState extends State<_TileCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.tile.onTap();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child:
            Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: widget.tile.gradient,
                      boxShadow: [
                        BoxShadow(
                          color: widget.tile.color.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: widget.tile.onTap,
                        splashColor: Colors.white.withOpacity(0.2),
                        highlightColor: Colors.white.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  widget.tile.icon,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.tile.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .animate()
                .fadeIn(delay: (500 + (widget.index * 100)).ms)
                .scale(delay: (500 + (widget.index * 100)).ms)
                .slideY(begin: 0.5, delay: (500 + (widget.index * 100)).ms),
      ),
    );
  }
}
