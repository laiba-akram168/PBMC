import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class MotherTherapyHomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Therapy Hub', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Quick Stats
            Row(
              children: [
                _buildStatCard('Upcoming', '2', Icons.calendar_today),
                _buildStatCard('Pending', '1', Icons.pending),
              ],
            ),

            // Quick Actions
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              children: [
                _buildActionButton('Find Psychiatrist', Icons.search, () {
                  Navigator.pushNamed(context, '/explore-psychiatrists');
                }),
                _buildActionButton('My Requests', Icons.request_page, () {
                  Navigator.pushNamed(context, '/appointment-status');
                }),
              ],
            ),

            // Next Appointment Card
            Card(
              child: ListTile(
                title: Text('Next Session'),
                subtitle: Text('Dr. Sarah - Tomorrow 10:00 AM'),
                trailing: Icon(Icons.arrow_forward),
                onTap: () => Navigator.pushNamed(context, '/appointment-status'),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Icon(icon, color: PBMCTheme.primaryColor),
              Text(title, style: TextStyle(fontSize: 12)),
              Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(String label, IconData icon, VoidCallback onPressed) {
    return Card(
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(icon, size: 30),
              SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}