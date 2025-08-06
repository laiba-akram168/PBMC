import 'package:flutter/material.dart';

class SleepMealsFluidsScreen extends StatefulWidget {
  @override
  _SleepMealsFluidsScreenState createState() => _SleepMealsFluidsScreenState();
}

class _SleepMealsFluidsScreenState extends State<SleepMealsFluidsScreen> {
  double _sleepHours = 7.0;
  int _waterGlasses = 8;
  final Map<String, bool> _meals = {
    'Breakfast': false,
    'Lunch': false,
    'Dinner': false,
    'Snacks': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Daily Wellness'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sleep Tracker
            _buildSectionTitle('Sleep Tracker'),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _sleepHours,
                    min: 0,
                    max: 12,
                    divisions: 24,
                    label: '${_sleepHours.toStringAsFixed(1)} hours',
                    onChanged: (value) {
                      setState(() {
                        _sleepHours = value;
                      });
                    },
                  ),
                ),
                Container(
                  width: 80,
                  alignment: Alignment.center,
                  child: Text(
                    '${_sleepHours.toStringAsFixed(1)}h',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),

            SizedBox(height: 24),

            // Hydration Tracker
            _buildSectionTitle('Hydration'),
            Text('Glasses of water today: $_waterGlasses'),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    setState(() {
                      if (_waterGlasses > 0) _waterGlasses--;
                    });
                  },
                ),
                SizedBox(width: 16),
                Wrap(
                  spacing: 4,
                  children: List.generate(10, (index) =>
                      Icon(
                        index < _waterGlasses
                            ? Icons.local_drink
                            : Icons.local_drink_outlined,
                        color: Colors.blue,
                        size: 32,
                      ),
                  ),
                ),
                SizedBox(width: 16),
                IconButton(
                  icon: Icon(Icons.add_circle_outline),
                  onPressed: () {
                    setState(() {
                      if (_waterGlasses < 20) _waterGlasses++;
                    });
                  },
                ),
              ],
            ),

            SizedBox(height: 24),

            // Meals Log
            _buildSectionTitle('Meals Log'),
            ..._meals.entries.map((entry) =>
                CheckboxListTile(
                  title: Text(entry.key),
                  value: entry.value,
                  onChanged: (bool? value) {
                    setState(() {
                      _meals[entry.key] = value ?? false;
                    });
                  },
                  secondary: Icon(Icons.restaurant_outlined),
                )
            ).toList(),

            SizedBox(height: 24),

            // Save Button
            Center(
              child: ElevatedButton(
                onPressed: _saveData,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  child: Text('Save Wellness Data'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _saveData() {
    // TODO: Save to database
    final wellnessData = {
      'sleepHours': _sleepHours,
      'waterGlasses': _waterGlasses,
      'meals': _meals,
      'date': DateTime.now(),
    };

    print('Saving wellness data: $wellnessData'); // Replace with actual save

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Wellness data saved')),
    );

    Navigator.pop(context);
  }
}