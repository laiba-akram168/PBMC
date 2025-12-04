import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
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
  final List<String> _suggestions = const [
    'Ibuprofen',
    'Acetaminophen',
    'Prenatal Vitamin',
    'Iron Supplement',
    'Stool Softener',
    'Antibiotic',
  ];
  final Map<String, bool> _scheduleTimes = {
    'Morning': false,
    'Noon': false,
    'Night': false,
  };

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  bool _loading = true;
  bool _saving = false;

  static const Map<String, int> _labelToHour = {
    'Morning': 8, // 8:00 AM
    'Noon': 12, // 12:00 PM
    'Night': 20, // 8:00 PM
  };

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
      ),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1, curve: Curves.elasticOut),
      ),
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        if (mounted) {
          _snack('Please sign in to continue', error: true);
          Navigator.of(context).pop();
        }
        return;
      }
      await _loadExistingMedications(uid);
    } catch (e) {
      _snack('Failed to load medications: $e', error: true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _animationController.forward();
      }
    }
  }

  Future<void> _loadExistingMedications(String uid) async {
    final col = _db.collection('users').doc(uid).collection('medications');
    final snap = await col.orderBy('createdAt', descending: true).get();
    final meds = snap.docs.map((d) {
      final data = d.data();
      return Medication(
        id: d.id,
        name: (data['name'] ?? '').toString(),
        schedule: List<String>.from(data['schedule'] ?? const []),
        taken: (data['taken'] ?? false) as bool,
      );
    }).toList();
    setState(() {
      _medications
        ..clear()
        ..addAll(meds);
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _medNameController.dispose();
    super.dispose();
  }

  // UI

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? PBMCTheme.cardColor
                : Colors.white,
            title: Text(
              'Medications & Reminders',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            elevation: 0,
            iconTheme: IconThemeData(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(2)),
            ),
            actions: [
              if (_saving)
                Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: PBMCTheme.buildBackground(
            context: context,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : FadeTransition(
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
                                    optionsBuilder: (TextEditingValue tev) {
                                      if (tev.text.isEmpty)
                                        return const Iterable<String>.empty();
                                      return _suggestions.where(
                                        (opt) => opt.toLowerCase().contains(
                                          tev.text.toLowerCase(),
                                        ),
                                      );
                                    },
                                    onSelected: (String selection) {
                                      _medNameController.text = selection;
                                    },
                                    fieldViewBuilder:
                                        (
                                          BuildContext context,
                                          TextEditingController controller,
                                          FocusNode focusNode,
                                          VoidCallback onFieldSubmitted,
                                        ) {
                                          return TextField(
                                            controller: controller,
                                            focusNode: focusNode,
                                            style: TextStyle(
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                            decoration: InputDecoration(
                                              labelText: 'Medication Name',
                                              labelStyle: TextStyle(
                                                color: Colors.white.withOpacity(
                                                  0.7,
                                                ),
                                                fontWeight: FontWeight.w500,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: BorderSide(
                                                  color: Colors.white
                                                      .withOpacity(0.5),
                                                  width: 1.5,
                                                ),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: BorderSide(
                                                  color: Colors.white
                                                      .withOpacity(0.3),
                                                  width: 1,
                                                ),
                                              ),
                                              suffixIcon: AnimatedButton(
                                                onTap: () {
                                                  if (controller.text
                                                      .trim()
                                                      .isNotEmpty) {
                                                    _addCustomMedication(
                                                      controller.text.trim(),
                                                    );
                                                  }
                                                },
                                                child: Container(
                                                  margin: const EdgeInsets.all(
                                                    8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Theme.of(
                                                      context,
                                                    ).primaryColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    Icons.add,
                                                    color:
                                                        Theme.of(
                                                              context,
                                                            ).brightness ==
                                                            Brightness.dark
                                                        ? Colors.white
                                                        : Colors.black87,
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
                                    children: _scheduleTimes.entries
                                        .map(
                                          (entry) => AnimatedChip(
                                            label: entry.key,
                                            selected: entry.value,
                                            onSelected: (selected) {
                                              HapticFeedback.lightImpact();
                                              setState(() {
                                                _scheduleTimes[entry.key] =
                                                    selected;
                                              });
                                            },
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  const SizedBox(height: 32),

                                  // Today's Medications
                                  _buildSectionHeader("Today's Medications"),
                                  if (_medications.isEmpty) _buildEmptyState(),
                                  ..._medications.map(
                                    (med) => AnimatedMedicationCard(
                                      key: ValueKey(med.id ?? med.name),
                                      medication: med,
                                      onStatusChanged: (taken) =>
                                          _toggleTaken(med, taken),
                                      onDelete: () => _deleteMedication(med),
                                    ),
                                  ),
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
                                  horizontal: 32,
                                  vertical: 16,
                                ),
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
                                      color: Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.3),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    'Save Medications',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black87,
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
      },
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
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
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

  // Actions

  void _addCustomMedication(String name) {
    final selectedTimes = _scheduleTimes.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    if (selectedTimes.isEmpty) {
      _snack('Please select at least one schedule time', error: true);
      return;
    }

    setState(() {
      _medications.add(
        Medication(name: name, schedule: selectedTimes, taken: false),
      );
      _medNameController.clear();
      _scheduleTimes.updateAll((key, value) => false);
    });
  }

  Future<void> _saveMedications() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      final medsCol = _db
          .collection('users')
          .doc(uid)
          .collection('medications');
      final queueCol = _db
          .collection('users')
          .doc(uid)
          .collection('notificationQueue');

      // Save any "unsaved" meds (without id)
      for (final med in _medications.where((m) => m.id == null)) {
        final docRef = medsCol.doc();
        final doc = {
          'name': med.name,
          'schedule': med.schedule,
          'taken': med.taken,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await docRef.set(doc);
        med.id = docRef.id;

        // Create reminder jobs
        for (final label in med.schedule) {
          final sendAt = _nextDateTimeForLabel(label);
          final jobRef = queueCol.doc();
          await jobRef.set({
            'title': 'Medication Reminder',
            'body': "It's time to take your ${med.name} ($label)",
            'type': 'medication', // for your NotificationScreen filtering
            'medicationId': med.id,
            'scheduleLabel': label,
            'sendAt': Timestamp.fromDate(sendAt), // when to push
            'createdAt': FieldValue.serverTimestamp(),
            'processed':
                false, // Cloud Function flips this to true after sending
          });
        }
      }

      _snack('Medications saved and reminders queued');
      if (mounted && context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      _snack('Save failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleTaken(Medication med, bool taken) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => med.taken = taken);
    try {
      if (med.id != null) {
        await _db
            .collection('users')
            .doc(uid)
            .collection('medications')
            .doc(med.id)
            .set({
              'taken': taken,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      }
    } catch (e) {
      _snack('Failed to update: $e', error: true);
    }
  }

  Future<void> _deleteMedication(Medication med) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final removeLocally = () {
      setState(() {
        _medications.removeWhere(
          (m) => (m.id ?? m.name) == (med.id ?? med.name),
        );
      });
    };

    if (med.id == null) {
      removeLocally();
      return;
    }

    try {
      await _db
          .collection('users')
          .doc(uid)
          .collection('medications')
          .doc(med.id)
          .delete();

      // (optional) also delete any future reminder jobs for this med that aren’t processed
      final jobs = await _db
          .collection('users')
          .doc(uid)
          .collection('notificationQueue')
          .where('medicationId', isEqualTo: med.id)
          .where('processed', isEqualTo: false)
          .get();
      for (final j in jobs.docs) {
        await j.reference.delete();
      }

      removeLocally();
      _snack('Medication deleted');
    } catch (e) {
      _snack('Delete failed: $e', error: true);
    }
  }

  // Helpers

  DateTime _nextDateTimeForLabel(String label) {
    final now = DateTime.now();
    final hour = _labelToHour[label] ?? 8;
    final scheduled = DateTime(now.year, now.month, now.day, hour);
    if (scheduled.isAfter(now)) return scheduled;
    return scheduled.add(const Duration(days: 1));
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: error
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).primaryColor,
      ),
    );
  }
}

class Medication {
  String? id;
  final String name;
  final List<String> schedule;
  bool taken;

  Medication({
    this.id,
    required this.name,
    required this.schedule,
    this.taken = false,
  });

  @override
  String toString() =>
      'Medication(id: $id, name: $name, schedule: $schedule, taken: $taken)';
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
          side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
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
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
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
                activeThumbColor: Theme.of(context).primaryColor,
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
                ),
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
        checkmarkColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black87,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.2), width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
