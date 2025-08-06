import 'package:flutter/material.dart';

class PainBleedingTracker extends StatefulWidget {
  @override
  _PainBleedingTrackerState createState() => _PainBleedingTrackerState();
}

class _PainBleedingTrackerState extends State<PainBleedingTracker> {
  double _painLevel = 0;
  final List<String> _painAreas = [
    'Back', 'Breast', 'C-section', 'Perineum', 'Abdomen', 'Head'
  ];
  final Map<String, bool> _selectedAreas = {};
  String? _bleedingType;
  String? _bleedingColor;
  final TextEditingController _commentsController = TextEditingController();

  final List<String> bleedingTypes = ['None', 'Light', 'Moderate', 'Heavy'];
  final List<String> bleedingColors = ['Red', 'Brown', 'Yellowish', 'Other'];

  @override
  void initState() {
    super.initState();
    // Initialize all pain areas as not selected
    for (var area in _painAreas) {
      _selectedAreas[area] = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pain & Bleeding Tracker'),
        actions: [
          IconButton(
            icon: Icon(Icons.history),
            onPressed: () {
              // TODO: Navigate to history screen
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pain Level Section
            _buildSectionTitle('Pain Level (0-10)'),
            Slider(
              value: _painLevel,
              min: 0,
              max: 10,
              divisions: 10,
              label: _painLevel.round().toString(),
              onChanged: (value) {
                setState(() {
                  _painLevel = value;
                });
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('No pain', style: TextStyle(color: Colors.grey)),
                Text('Severe pain', style: TextStyle(color: Colors.red)),
              ],
            ),

            SizedBox(height: 24),

            // Pain Area Section
            _buildSectionTitle('Pain Area(s)'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _painAreas.map((area) =>
                  FilterChip(
                    label: Text(area),
                    selected: _selectedAreas[area] ?? false,
                    onSelected: (selected) {
                      setState(() {
                        _selectedAreas[area] = selected;
                      });
                    },
                  ),
              ).toList(),
            ),

            SizedBox(height: 24),

            // Bleeding Type Section
            _buildSectionTitle('Bleeding Type'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: bleedingTypes.map((type) =>
                    Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(type),
                        selected: _bleedingType == type,
                        onSelected: (selected) {
                          setState(() {
                            _bleedingType = selected ? type : null;
                          });
                        },
                      ),
                    ),
                ).toList(),
              ),
            ),

            SizedBox(height: 16),

            // Bleeding Color Section (only shown if bleeding is selected)
            if (_bleedingType != null && _bleedingType != 'None')
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Bleeding Color'),
                  DropdownButtonFormField<String>(
                    value: _bleedingColor,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Select color',
                    ),
                    items: bleedingColors.map((color) =>
                        DropdownMenuItem(
                          value: color,
                          child: Text(color),
                        ),
                    ).toList(),
                    onChanged: (value) {
                      setState(() {
                        _bleedingColor = value;
                      });
                    },
                  ),
                ],
              ),

            SizedBox(height: 24),

            // Comments Section
            _buildSectionTitle('Additional Comments'),
            TextField(
              controller: _commentsController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Add any additional notes...',
                border: OutlineInputBorder(),
              ),
            ),

            SizedBox(height: 32),

            Center(
              child: ElevatedButton(
                onPressed: _saveEntry,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  child: Text('Save Entry'),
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

  void _saveEntry() {
    // Get selected pain areas
    final selectedAreas = _selectedAreas.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    // Validate bleeding color is selected if bleeding type is not None
    if (_bleedingType != null &&
        _bleedingType != 'None' &&
        _bleedingColor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select bleeding color')),
      );
      return;
    }

    // TODO: Save to database
    final entryData = {
      'painLevel': _painLevel,
      'painAreas': selectedAreas,
      'bleedingType': _bleedingType,
      'bleedingColor': _bleedingColor,
      'comments': _commentsController.text,
      'timestamp': DateTime.now(),
    };

    print('Saving entry: $entryData'); // Replace with actual database save

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Entry saved successfully')),
    );

    // Clear form if needed or navigate back
    Navigator.pop(context);
  }
}