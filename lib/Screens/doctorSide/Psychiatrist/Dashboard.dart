import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class PsychiatristDashboardScreen extends StatelessWidget {
  const PsychiatristDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Dashboard Overview', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
            // KPI Cards Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _buildKPICard('Total Appointments', '24', Icons.calendar_today, PBMCTheme.primaryColor),
                _buildKPICard('Pending Requests', '5', Icons.pending_actions, PBMCTheme.warningColor),
                _buildKPICard('Completed Sessions', '18', Icons.check_circle, PBMCTheme.successColor),
                _buildKPICard('Total Earnings', '₨24,500', Icons.monetization_on, PBMCTheme.accentColor),
              ],
            ),
            const SizedBox(height: 24),

            // Appointments Chart
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weekly Appointments',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: SfCartesianChart(
                      primaryXAxis: CategoryAxis(),
                      // series: <ChartSeries>[
                      //   ColumnSeries<ChartData, String>(
                      //     dataSource: [
                      //       ChartData('Mon', 4),
                      //       ChartData('Tue', 6),
                      //       ChartData('Wed', 3),
                      //       ChartData('Thu', 5),
                      //       ChartData('Fri', 2),
                      //       ChartData('Sat', 7),
                      //       ChartData('Sun', 1),
                      //     ],
                      //     xValueMapper: (ChartData data, _) => data.x,
                      //     yValueMapper: (ChartData data, _) => data.y,
                      //     color: PBMCTheme.primaryColor,
                      //     borderRadius: BorderRadius.circular(4),
                      //   )
                      // ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Quick Actions
            Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 2.5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildActionCard('Manage Requests', Icons.request_page, () => Navigator.pushNamed(context, '/requests')),
                _buildActionCard('Start Session', Icons.video_call, () => Navigator.pushNamed(context, '/live-session')),
                _buildActionCard('View History', Icons.history, () => Navigator.pushNamed(context, '/history')),
                _buildActionCard('Messages', Icons.message, () => Navigator.pushNamed(context, '/messages')),
              ],
            ),
          ],
        ),
      ),
    )
    );
  }

  Widget _buildKPICard(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, VoidCallback onTap) {
    return Card(
      elevation: 0,
      color: PBMCTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: PBMCTheme.primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: PBMCTheme.primaryColor),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChartData {
  final String x;
  final double y;

  ChartData(this.x, this.y);
}