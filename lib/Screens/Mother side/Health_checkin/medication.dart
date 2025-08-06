import 'package:flutter/material.dart';

class MedicationsRemindersScreen extends StatefulWidget {
  @override
  _MedicationsRemindersScreenState createState() =>
      _MedicationsRemindersScreenState();
}

class _MedicationsRemindersScreenState extends State<MedicationsRemindersScreen> {
  final List<Medication> _medications = [];
  final TextEditingController _medNameController = TextEditingController();
  final List<String> _suggestions = [
    'Ibuprofen', 'Acetaminophen', 'Prenatal Vitamin',
    'Iron Supplement', 'Stool Softener', 'Antibiotic'
  ];
  final Map<String, bool> _scheduleTimes = {
    'Morning': false,
    'Noon': false,
    'Night': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Medications & Reminders'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Add Medication Section
                  _buildSectionTitle('Add Medication'),
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text == '') {
                        return const Iterable<String>.empty();
                      }
                      return _suggestions.where((option) =>
                          option.toLowerCase().contains(
                              textEditingValue.text.toLowerCase()
                          )
                      );
                    },
                    onSelected: (String selection) {
                      _medNameController.text = selection;
                    },
                    fieldViewBuilder: (
                        BuildContext context,
                        TextEditingController controller,
                        FocusNode focusNode,
                        VoidCallback onFieldSubmitted
                        ) {
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: InputDecoration(
                          labelText: 'Medication Name',
                          suffixIcon: IconButton(
                            icon: Icon(Icons.add),
                            onPressed: () {
                              if (controller.text.isNotEmpty) {
                                _addCustomMedication(controller.text);
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),

                  SizedBox(height: 16),

                  // Schedule Section
                  _buildSectionTitle('Schedule'),
                  Wrap(
                    spacing: 8,
                    children: _scheduleTimes.entries.map((entry) =>
                        FilterChip(
                          label: Text(entry.key),
                          selected: entry.value,
                          onSelected: (selected) {
                            setState(() {
                              _scheduleTimes[entry.key] = selected;
                            });
                          },
                        ),
                    ).toList(),
                  ),

                  SizedBox(height: 24),

                  // Current Medications
                  _buildSectionTitle('Today\'s Medications'),
                  if (_medications.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No medications added yet',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ..._medications.map((med) =>
                      MedicationCard(
                        medication: med,
                        onStatusChanged: (taken) {
                          setState(() {
                            med.taken = taken;
                          });
                        },
                        onDelete: () {
                          setState(() {
                            _medications.remove(med);
                          });
                        },
                      ),
                  ),
                ],
              ),
            ),
          ),

          // Save Button
          Padding(
            padding: EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: _saveMedications,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                child: Text('Save Medications'),
              ),
            ),
          ),
        ],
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

  void _addCustomMedication(String name) {
    final selectedTimes = _scheduleTimes.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    if (selectedTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select at least one schedule time')),
      );
      return;
    }

    setState(() {
      _medications.add(Medication(
        name: name,
        schedule: selectedTimes,
        taken: false,
      ));
      _medNameController.clear();
      // Reset schedule times
      for (var key in _scheduleTimes.keys) {
        _scheduleTimes[key] = false;
      }
    });
  }

  void _saveMedications() {
    // TODO: Save to database and set up reminders
    print('Saving medications: $_medications');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Medications saved and reminders set')),
    );

    Navigator.pop(context);
  }
}

class Medication {
  final String name;
  final List<String> schedule;
  bool taken;

  Medication({
    required this.name,
    required this.schedule,
    this.taken = false,
  });

  @override
  String toString() {
    return 'Medication(name: $name, schedule: $schedule, taken: $taken)';
  }
}

class MedicationCard extends StatelessWidget {
  final Medication medication;
  final Function(bool) onStatusChanged;
  final VoidCallback onDelete;

  const MedicationCard({
    required this.medication,
    required this.onStatusChanged,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  medication.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'Schedule: ${medication.schedule.join(", ")}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            SizedBox(height: 8),
            SwitchListTile(
              title: Text('Taken'),
              value: medication.taken,
              onChanged: onStatusChanged,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}