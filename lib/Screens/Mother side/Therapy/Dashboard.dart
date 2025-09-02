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

class MotherTherapyHomeScreen extends StatelessWidget {
  const MotherTherapyHomeScreen({super.key});



  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _latestCompletedAppt() async {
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
      // Fallback: fetch a small batch and sort on client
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
        return bt.compareTo(at); // newest first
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
    // Navigate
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
        // requestId optional; omit unless you store a different value
      ),
    );
  }

  // ===== UI =====

  @override
  Widget build(BuildContext context) {
    final tiles = <_QuickTile>[
      _QuickTile(
        title: 'Explore Psychiatrists',
        icon: Icons.search,
        onTap: () => _push(context, const ExploreScreen()),
      ),
      _QuickTile(
        title: 'Upcoming Sessions',
        icon: Icons.video_call,
        onTap: () => _push(context, const UpcomingSessionScreen()),
      ),
      _QuickTile(
        title: 'Prescriptions',
        icon: Icons.receipt_long,
        onTap: () => _openLatestPrescription(context),
      ),
      _QuickTile(
        title: 'Alerts',
        icon: Icons.notifications,
        onTap: () => _push(context, const NotificationsScreen()),
      ),
      _QuickTile(
        title: 'Rate Sessions',
        icon: Icons.star,
        onTap: () => _openRating(context),
      ),
      _QuickTile(
        title: 'Requests',
        icon: Icons.list,
        onTap: () => _push(context, const MyRequestsScreen()),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Therapy', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: PBMCTheme.buildBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _SectionHeader('Get Support'),
            const SizedBox(height: 12),
            _Grid(tiles: tiles),
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 18,
      ),
    );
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
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.2,
      ),
      itemBuilder: (_, i) => _TileCard(tile: tiles[i]),
    );
  }
}

class _QuickTile {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  _QuickTile({required this.title, required this.icon, required this.onTap});
}

class _TileCard extends StatelessWidget {
  final _QuickTile tile;
  const _TileCard({required this.tile});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withOpacity(0.1),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: tile.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tile.icon, color: PBMCTheme.accentColor, size: 28),
              const SizedBox(height: 8),
              Text(
                tile.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
