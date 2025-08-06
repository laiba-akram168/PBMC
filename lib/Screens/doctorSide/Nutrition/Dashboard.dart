import 'package:flutter/material.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/Earning.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/PlanRevisionScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'Notification.dart';
import 'PlanHistory.dart';
import 'UploadRecoveryPlanScreen.dart';

class NutritionistDashboardScreen extends StatefulWidget {
  const NutritionistDashboardScreen({super.key});

  @override
  State<NutritionistDashboardScreen> createState() => _NutritionistDashboardScreenState();
}

class _NutritionistDashboardScreenState extends State<NutritionistDashboardScreen> with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;
  String _doctorId = '';
  List feedbacks = [];
  int totalPlans = 0;
  int pendingPlans = 0;
  int completedPlans = 0;
  double avgRating = 0;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: const Interval(0, 0.5, curve: Curves.easeIn)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildKPISection(),
                    const SizedBox(height: 24),
                    _buildFeedbackSection(),
                    const SizedBox(height: 24),
                    _buildQuickActions(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Nutritionist Dashboard', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: PBMCTheme.textPrimary)),
        IconButton(
          icon: const Icon(Icons.notifications),
          color: PBMCTheme.textPrimary,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NutritionistNotificationScreen(doctorId: _doctorId)),
            );
          },
        ),
      ],
    );
  }

  Widget _buildKPISection() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      children: [
        _buildAnimatedKPICard('Total Plans', '$totalPlans', Icons.assignment, PBMCTheme.accentColor),
        _buildAnimatedKPICard('Pending Requests', '$pendingPlans', Icons.pending_actions, PBMCTheme.warningColor),
        _buildAnimatedKPICard('Completed Plans', '$completedPlans', Icons.check_circle, PBMCTheme.successColor),
        _buildAnimatedKPICard('Avg. Rating', avgRating.toStringAsFixed(1), Icons.star, PBMCTheme.accentColor),
      ],
    );
  }

  Widget _buildAnimatedKPICard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: PBMCTheme.primaryColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontSize: 12, color: PBMCTheme.accentColor)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PBMCTheme.accentColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackSection() {
    if (feedbacks.isEmpty) {
      return Text("No recent feedback found", style: TextStyle(color: PBMCTheme.textSecondary));
    }
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: PBMCTheme.cardColor.withOpacity(0.7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Feedback', style: TextStyle(fontWeight: FontWeight.bold, color: PBMCTheme.textPrimary)),
            const SizedBox(height: 8),
            ...feedbacks.map((f) => ListTile(
              leading: CircleAvatar(child: Text(f['name'].toString()[0])),
              title: Text(f['name'] ?? '', style: TextStyle(color: PBMCTheme.textPrimary)),
              subtitle: Text(f['comment'] ?? '', style: TextStyle(color: PBMCTheme.textSecondary)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 16),
                  Text('${f['rating']}', style: TextStyle(color: PBMCTheme.textPrimary)),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: TextStyle(fontWeight: FontWeight.bold, color: PBMCTheme.textPrimary)),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 2.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildAnimatedActionButton('Plan Revision', Icons.add, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => PlanRevisionScreen(doctorId: _doctorId)));
            }),
            _buildAnimatedActionButton('Earning', Icons.list_alt, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => EarningScreen(doctorId: _doctorId)));
            }),
            _buildAnimatedActionButton('Upload Plan', Icons.upload, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => UploadRecoveryPlanScreen()));
            }),
            _buildAnimatedActionButton('View History', Icons.history, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => PlanHistoryScreen()));
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildAnimatedActionButton(String label, IconData icon, VoidCallback onPressed) {
    return ElevatedButton.icon(
      icon: Icon(icon, size: 20),
      label: Text(label),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: PBMCTheme.primaryColor,
        foregroundColor: PBMCTheme.accentColor,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
      ),
    );
  }
}
