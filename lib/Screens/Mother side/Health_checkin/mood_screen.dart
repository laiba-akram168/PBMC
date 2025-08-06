import 'package:flutter/material.dart';

class MoodMentalHealthScreen extends StatefulWidget {
  @override
  _MoodMentalHealthScreenState createState() => _MoodMentalHealthScreenState();
}

class _MoodMentalHealthScreenState extends State<MoodMentalHealthScreen> {
  String? selectedMood;
  List<int?> questionRatings = List.filled(5, null);
  TextEditingController noteController = TextEditingController();

  final List<String> questions = [
    "I've felt happy and content",
    "I've been able to cope with daily tasks",
    "I've had support when needed",
    "I've felt anxious or worried",
    "I've had troubling thoughts"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mood & Mental Health'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How are you feeling today?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMoodOption('😊', 'Happy'),
                _buildMoodOption('😌', 'Okay'),
                _buildMoodOption('😐', 'Neutral'),
                _buildMoodOption('😔', 'Sad'),
                _buildMoodOption('😥', 'Anxious'),
              ],
            ),

            SizedBox(height: 32),
            Text(
              'Weekly Mental Health Check',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text(
              'Rate how you felt this week (1 = Strongly Disagree, 5 = Strongly Agree)',
              style: TextStyle(color: Colors.grey[600]),
            ),
            SizedBox(height: 16),

            ...List.generate(questions.length, (index) =>
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(questions[index]),
                        ),
                        SizedBox(width: 8),
                        _buildRatingSlider(index),
                      ],
                    ),
                    SizedBox(height: 12),
                  ],
                )
            ),

            SizedBox(height: 24),
            Text(
              'Additional Notes (Optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write any additional thoughts...',
                border: OutlineInputBorder(),
              ),
            ),

            SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    foregroundColor: Colors.black,
                  ),
                ),
                ElevatedButton(
                  onPressed: _submitForm,
                  child: Text('Submit'),
                ),
                TextButton(
                  onPressed: () {
                    // TODO: Navigate to trends screen
                  },
                  child: Text('View Trends'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodOption(String emoji, String label) {
    return Column(
      children: [
        ChoiceChip(
          label: Text(emoji, style: TextStyle(fontSize: 24)),
          selected: selectedMood == label,
          onSelected: (selected) {
            setState(() {
              selectedMood = selected ? label : null;
            });
          },
          selectedColor: Colors.blue[100],
        ),
        SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildRatingSlider(int questionIndex) {
    return Container(
      width: 150,
      child: Slider(
        value: questionRatings[questionIndex]?.toDouble() ?? 3.0,
        min: 1,
        max: 5,
        divisions: 4,
        label: questionRatings[questionIndex]?.toString() ?? '3',
        onChanged: (value) {
          setState(() {
            questionRatings[questionIndex] = value.round();
          });
        },
      ),
    );
  }

  void _submitForm() {
    if (selectedMood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select your mood')),
      );
      return;
    }

    // TODO: Save data to database
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mood and mental health data saved')),
    );
    Navigator.pop(context);
  }
}