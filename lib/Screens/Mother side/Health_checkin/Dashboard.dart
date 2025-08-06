import 'package:flutter/material.dart';
import 'package:pbmc/Screens/Mother%20side/Health_checkin/pain_tracker_screen.dart';
import 'package:pbmc/Screens/Mother%20side/Health_checkin/vitals_input_screen.dart';

import 'Nutrition_screen.dart';
import 'medication.dart';
import 'mood_screen.dart';

class DailyHealthDashboard extends StatefulWidget {
  @override
  _DailyHealthDashboardState createState() => _DailyHealthDashboardState();
}

class _DailyHealthDashboardState extends State<DailyHealthDashboard> {
  Map<String, bool> todaysChecklist = {
    'Walked': false,
    'Slept well': false,
    'Took meds': false,
  };

  String? selectedMood;

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = Theme.of(context).primaryColor;
    final Color secondaryColor = Theme.of(context).colorScheme.secondary;
    final Color accentColor = Theme.of(context).colorScheme.primaryContainer;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daily Health Dashboard',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Vitals Summary Section
            _buildSectionTitle('Vitals Summary'),
            GridView.count(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildVitalCard(
                  context,
                  title: 'Blood Pressure',
                  value: '--/--',
                  icon: Icons.monitor_heart_outlined,
                  onTap: () => _navigateToVitals(context),
                  color: primaryColor,
                ),
                _buildVitalCard(
                  context,
                  title: 'Temperature',
                  value: '--°C',
                  icon: Icons.thermostat_outlined,
                  onTap: () => _navigateToVitals(context),
                  color: primaryColor,
                ),
                _buildVitalCard(
                  context,
                  title: 'Heart Rate',
                  value: '-- bpm',
                  icon: Icons.favorite_outline,
                  onTap: () => _navigateToVitals(context),
                  color: primaryColor,
                ),
                _buildVitalCard(
                  context,
                  title: 'Respiratory',
                  value: '-- rpm',
                  icon: Icons.air_outlined,
                  onTap: () => _navigateToVitals(context),
                  color: primaryColor,
                ),
              ],
            ),

            SizedBox(height: 24),

            // 2. Mood Check Section
            _buildSectionTitle('How are you feeling today?'),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMoodButton('😊', 'Happy', primaryColor),
                _buildMoodButton('😌', 'Okay', primaryColor),
                _buildMoodButton('😐', 'Neutral', primaryColor),
                _buildMoodButton('😔', 'Sad', primaryColor),
                _buildMoodButton('😥', 'Anxious', primaryColor),
              ],
            ),

            SizedBox(height: 24),

            // 3. Quick Access Trackers
            _buildSectionTitle('Health Trackers'),
            GridView.count(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildTrackerCard(
                  context,
                  title: 'Pain & Bleeding',
                  icon: Icons.healing_outlined,
                  onTap: () => _navigateToPainTracker(context),
                  color: primaryColor,
                ),
                _buildTrackerCard(
                  context,
                  title: 'Sleep & Meals',
                  icon: Icons.local_dining_outlined,
                  onTap: () => _navigateToWellness(context),
                  color: primaryColor,
                ),
                _buildTrackerCard(
                  context,
                  title: 'Medications',
                  icon: Icons.medical_services_outlined,
                  onTap: () => _navigateToMedications(context),
                  color: primaryColor,
                ),
                _buildTrackerCard(
                  context,
                  title: 'Mental Health',
                  icon: Icons.psychology_outlined,
                  onTap: () => _navigateToMoodTracker(context),
                  color: primaryColor,
                ),
              ],
            ),

            SizedBox(height: 24),

            // 4. Today's Checklist
            _buildSectionTitle('Today\'s Checklist'),
            ...todaysChecklist.entries.map((entry) =>
                CheckboxListTile(
                  title: Text(entry.key),
                  value: entry.value,
                  onChanged: (bool? value) {
                    setState(() {
                      todaysChecklist[entry.key] = value ?? false;
                    });
                  },
                  secondary: _getChecklistIcon(entry.key, primaryColor),
                )
            ).toList(),
          ],
        ),
      ),
    );
  }

  // Navigation Methods
  void _navigateToVitals(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VitalsInputScreen(),
        settings: RouteSettings(name: '/vitals'),
      ),
    );
  }

  void _navigateToMoodTracker(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MoodMentalHealthScreen(),
        settings: RouteSettings(name: '/mood'),
      ),
    );
  }

  void _navigateToPainTracker(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PainBleedingTracker(),
        settings: RouteSettings(name: '/pain'),
      ),
    );
  }

  void _navigateToWellness(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SleepMealsFluidsScreen(),
        settings: RouteSettings(name: '/wellness'),
      ),
    );
  }

  void _navigateToMedications(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedicationsRemindersScreen(),
        settings: RouteSettings(name: '/medications'),
      ),
    );
  }


  // Widget Building Methods
  Widget _buildVitalCard(BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackerCard(BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMoodButton(String emoji, String label, Color activeColor) {
    return Column(
      children: [
        IconButton(
          icon: Text(emoji, style: TextStyle(fontSize: 28)),
          onPressed: () {
            setState(() {
              selectedMood = label;
            });
          },
          style: IconButton.styleFrom(
            backgroundColor: selectedMood == label
                ? activeColor.withOpacity(0.2)
                : Colors.grey[100],
            shape: CircleBorder(),
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Icon? _getChecklistIcon(String key, Color color) {
    switch(key) {
      case 'Walked': return Icon(Icons.directions_walk, color: color);
      case 'Slept well': return Icon(Icons.bedtime_outlined, color: color);
      case 'Took meds': return Icon(Icons.medical_services_outlined, color: color);
      default: return null;
    }
  }
}