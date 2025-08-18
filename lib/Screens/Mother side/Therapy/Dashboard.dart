import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'ExploreScreen.dart';
import 'Perscription.dart';
import 'Rating.dart';
import 'Request_List.dart';
import 'upcomingSession.dart';
import 'Notification.dart';

class MotherTherapyHomeScreen extends StatelessWidget {
  const MotherTherapyHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String appointmentId = '...';
    final String doctorName = '...';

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
        onTap: () => _push(context,
       PerscriptionScreen(appointmentId: appointmentId))
        ),
      _QuickTile(
        title: 'Alerts',
        icon: Icons.notifications,
        onTap: () => _push(context, const NotificationsScreen()),
      ),
      _QuickTile(
        title: 'Rate Sessions',
        icon: Icons.star,
        onTap: () => _push(context, RatingScreen(appointmentId: appointmentId, doctorName:doctorName)),
      ),
      _QuickTile(
        title: 'Requests',
        icon: Icons.list,
        onTap: () => _push(context, const MyRequestsScreen()),
      ),
    ];


    return Scaffold(
      appBar: AppBar(
        title: const Text('Therapy'),
        backgroundColor: PBMCTheme.cardColor,
      ),
      body: PBMCTheme.buildBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionHeader('Get Support'),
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
      color: Colors.white,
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
              Icon(tile.icon, color: PBMCTheme.primaryColor, size: 28),
              const SizedBox(height: 8),
              Text(
                tile.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black87,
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
