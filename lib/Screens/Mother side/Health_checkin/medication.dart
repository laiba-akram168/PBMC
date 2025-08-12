import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class MedicationsRemindersScreen extends StatefulWidget {
  @override
  _MedicationsRemindersScreenState createState() =>
      _MedicationsRemindersScreenState();
}

class _MedicationsRemindersScreenState extends State<MedicationsRemindersScreen>
    with SingleTickerProviderStateMixin {
  final List<Medication> _medications = [];
  final TextEditingController _medNameController = TextEditingController();
  final List<String> _suggestions = [
    'Ibuprofen',
    'Acetaminophen',
    'Prenatal Vitamin',
    'Iron Supplement',
    'Stool Softener',
    'Antibiotic'
  ];
  final Map<String, bool> _scheduleTimes = {
    'Morning': false,
    'Noon': false,
    'Night': false,
  };

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: const Interval(0, 0.5, curve: Curves.easeInOut),
        ));
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: const Interval(0.3, 1, curve: Curves.elasticOut),
        ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _medNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        title: const Text('Medications & Reminders', style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        )),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader('Add Medication'),
                        const SizedBox(height: 16),
                        Autocomplete<String>(
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            if (textEditingValue.text == '') {
                              return const Iterable<String>.empty();
                            }
                            return _suggestions.where((option) => option
                                .toLowerCase()
                                .contains(textEditingValue.text.toLowerCase()));
                          },
                          onSelected: (String selection) {
                            _medNameController.text = selection;
                          },
                          fieldViewBuilder: (
                              BuildContext context,
                              TextEditingController controller,
                              FocusNode focusNode,
                              VoidCallback onFieldSubmitted,
                              ) {
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Medication Name',
                                labelStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontWeight: FontWeight.w500,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.5),
                                    width: 1.5,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                suffixIcon: AnimatedButton(
                                  onTap: () {
                                    if (controller.text.isNotEmpty) {
                                      _addCustomMedication(controller.text);
                                    }
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // Schedule Section
                        _buildSectionHeader('Schedule'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: _scheduleTimes.entries.map((entry) =>
                              AnimatedChip(
                                label: entry.key,
                                selected: entry.value,
                                onSelected: (selected) {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    _scheduleTimes[entry.key] = selected;
                                  });
                                },
                              )).toList(),
                        ),

                        const SizedBox(height: 32),

                        // Today's Medications
                        _buildSectionHeader('Today\'s Medications'),
                        if (_medications.isEmpty)
                          _buildEmptyState(),
                        ..._medications.map((med) =>
                            AnimatedMedicationCard(
                              key: ValueKey(med.name),
                              medication: med,
                              onStatusChanged: (taken) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  med.taken = taken;
                                });
                              },
                              onDelete: () {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _medications.remove(med);
                                });
                              },
                            )),
                      ],
                    ),
                  ),
                ),

                // Save Button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: AnimatedButton(
                    onTap: _saveMedications,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [
                            PBMCTheme.cardColor,
                            PBMCTheme.primaryColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).primaryColor.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'Save Medications',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.white.withOpacity(0.3),
                  Colors.white,
                  Colors.white.withOpacity(0.3),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.medication_outlined,
            size: 64,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No medications added yet',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first medication above',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
          ),
        ],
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
        SnackBar(
          content: const Text('Please select at least one schedule time'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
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
      SnackBar(
        content: const Text('Medications saved and reminders set'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        backgroundColor: Theme.of(context).primaryColor,
      ),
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

class AnimatedMedicationCard extends StatelessWidget {
  final Medication medication;
  final Function(bool) onStatusChanged;
  final VoidCallback onDelete;

  const AnimatedMedicationCard({
    required Key key,
    required this.medication,
    required this.onStatusChanged,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Card(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        elevation: 0,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    medication.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  AnimatedButton(
                    onTap: onDelete,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.delete_outline,
                        color: Colors.white.withOpacity(0.7),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Schedule: ${medication.schedule.join(", ")}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: Text(
                  'Taken',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                value: medication.taken,
                onChanged: onStatusChanged,
                contentPadding: EdgeInsets.zero,
                activeColor: Theme.of(context).primaryColor,
                inactiveTrackColor: Colors.grey[600],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnimatedChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Function(bool) onSelected;

  const AnimatedChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: selected
            ? [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ]
            : null,
      ),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : Colors.white.withOpacity(0.8),
          ),
        ),
        selected: selected,
        onSelected: onSelected,
        selectedColor: Theme.of(context).primaryColor,
        backgroundColor: Colors.white.withOpacity(0.1),
        checkmarkColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
      ),
    );
  }
}

class AnimatedButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Duration duration;

  const AnimatedButton({
    required this.child,
    required this.onTap,
    this.duration = const Duration(milliseconds: 100),
  });

  @override
  _AnimatedButtonState createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: () {
        widget.onTap();
        setState(() => _isPressed = false);
      },
      child: AnimatedScale(
        duration: widget.duration,
        scale: _isPressed ? 0.9 : 1,
        child: widget.child,
      ),
    );
  }
}