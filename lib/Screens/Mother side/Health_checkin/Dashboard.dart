import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother side/Health_checkin/pain_tracker_screen.dart';
import 'package:pbmc/Screens/Mother side/Health_checkin/vitals_input_screen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/health_checkin_reminder_service.dart';

import 'Nutrition_screen.dart';
import 'medication.dart';
import 'mood_screen.dart';

// Firestore/Auth
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DailyHealthDashboard extends StatefulWidget {
  @override
  _DailyHealthDashboardState createState() => _DailyHealthDashboardState();
}

class _DailyHealthDashboardState extends State<DailyHealthDashboard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  String? _uid;
  String get _dayId => DateFormat('yyyyMMdd').format(DateTime.now());
  String get _docId => '${_uid}_$_dayId';

  Map<String, bool> todaysChecklist = {
    'Walked': false,
    'Slept well': false,
    'Took meds': false,
  };
  String? selectedMood;
  int? _bpSys;
  int? _bpDia;
  double? _tempC;
  int? _heartRate;
  int? _respRate;

  bool _loading = true;
  bool _saving = false;

  // Reminder settings
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 1.0, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.2, 0.8, curve: Curves.easeOutQuad),
          ),
        );

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        if (mounted) {
          _snack('Please sign in to continue');
          Navigator.of(context).pop();
        }
        return;
      }
      _uid = user.uid;
      await _loadToday();
      await _loadReminderSettings();
    } catch (e) {
      _snack('Failed to load dashboard: $e', error: true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _controller.forward();
      }
    }
  }

  Future<void> _loadReminderSettings() async {
    final settings = await HealthCheckinReminderService.getReminderSettings();
    if (mounted) {
      setState(() {
        _reminderEnabled = settings['enabled'] as bool;
        _reminderTime = TimeOfDay(
          hour: settings['hour'] as int,
          minute: settings['minute'] as int,
        );
      });
    }
  }

  Future<void> _loadToday() async {
    if (_uid == null) return;
    final docRef = _db.collection('healthCheckins').doc(_docId);
    final snap = await docRef.get();

    if (!snap.exists) {
      await docRef.set({
        'userId': _uid,
        'date': FieldValue.serverTimestamp(),
        'mood': null,
        'checklist': todaysChecklist,
        'vitals': {
          'bpSys': null,
          'bpDia': null,
          'tempC': null,
          'heartRate': null,
          'respRate': null,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    final data = snap.data() ?? {};
    final cl = Map<String, dynamic>.from(data['checklist'] ?? {});
    setState(() {
      selectedMood = data['mood']?.toString();
      todaysChecklist = {
        'Walked': (cl['Walked'] ?? false) as bool,
        'Slept well': (cl['Slept well'] ?? false) as bool,
        'Took meds': (cl['Took meds'] ?? false) as bool,
      };

      final v = Map<String, dynamic>.from(data['vitals'] ?? {});
      _bpSys = _toInt(v['bpSys']);
      _bpDia = _toInt(v['bpDia']);
      _tempC = _toDouble(v['tempC']);
      _heartRate = _toInt(v['heartRate']);
      _respRate = _toInt(v['respRate']);
    });
  }

  int? _toInt(dynamic n) =>
      (n == null) ? null : (n is int ? n : int.tryParse(n.toString()));
  double? _toDouble(dynamic n) => (n == null)
      ? null
      : (n is num ? n.toDouble() : double.tryParse(n.toString()));
  Future<void> _saveField(String field, dynamic value) async {
    if (_uid == null) return;
    setState(() => _saving = true);

    final docRef = _db.collection('healthCheckins').doc(_docId);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          tx.set(docRef, {
            'userId': _uid,
            'date': FieldValue.serverTimestamp(),
            'mood': null,
            'checklist': {
              'Walked': false,
              'Slept well': false,
              'Took meds': false,
            },
            'vitals': {
              'bpSys': null,
              'bpDia': null,
              'tempC': null,
              'heartRate': null,
              'respRate': null,
            },
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.set(docRef, {
          field: value,
          'updatedAt': FieldValue.serverTimestamp(),
          'userId': _uid,
        }, SetOptions(merge: true));
      });
    } catch (e) {
      _snack('Save failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveChecklist() => _saveField('checklist', todaysChecklist);
  Future<void> _saveMood(String? mood) => _saveField('mood', mood);

  Future<void> _refreshVitalsFromFirestore() async {
    try {
      await _loadToday();
    } catch (e) {
      _snack('Couldn\'t refresh vitals: $e', error: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? PBMCTheme.errorColor : PBMCTheme.primaryColor,
      ),
    );
  }

  void _showReminderSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ReminderSettingsSheet(
        enabled: _reminderEnabled,
        time: _reminderTime,
        onSave: (enabled, time) async {
          try {
            if (enabled) {
              await HealthCheckinReminderService.enableReminder(
                hour: time.hour,
                minute: time.minute,
              );
              _snack('Daily reminder set for ${time.format(context)}');
            } else {
              await HealthCheckinReminderService.disableReminder();
              _snack('Daily reminder disabled');
            }
            setState(() {
              _reminderEnabled = enabled;
              _reminderTime = time;
            });
          } catch (e) {
            _snack('Failed to update reminder: $e', error: true);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = PBMCTheme.motherPrimary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daily Health Dashboard',
          style: TextStyle(color: PBMCTheme.motherTextPrimary),
        ),
        backgroundColor: PBMCTheme.motherCardLight,
        elevation: 0,
        iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherCardGradient,
          ),
        ),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          IconButton(
            icon: Icon(
              _reminderEnabled
                  ? Icons.notifications_active
                  : Icons.notifications_outlined,
              color: _reminderEnabled
                  ? PBMCTheme.motherSecondary
                  : PBMCTheme.motherTextSecondary,
            ),
            tooltip: 'Reminder Settings',
            onPressed: _showReminderSettings,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // Mother Side Gradient Background
                Container(
                  decoration: const BoxDecoration(
                    gradient: PBMCTheme.motherSideGradient,
                  ),
                ),
                // Content
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return FadeTransition(
                      opacity: _fadeAnimation,
                      child: Transform.scale(
                        scale: _scaleAnimation.value,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SlideTransition(
                                position: _slideAnimation,
                                child: _buildWelcomeHeader(context),
                              ),
                              const SizedBox(height: 24),

                              // Vitals Summary
                              _buildSectionTitle(
                                'Vitals Summary',
                                animation: _controller,
                              ),
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 2,
                                childAspectRatio: 1.5,
                                mainAxisSpacing: 1,
                                crossAxisSpacing: 1,
                                children: [
                                  _buildAnimatedVitalCard(
                                    context,
                                    title: 'Blood Pressure',
                                    value: _bpSys != null && _bpDia != null
                                        ? '${_bpSys!}/${_bpDia!}'
                                        : '—',
                                    icon: Icons.monitor_heart_outlined,
                                    onTap: () => _navigateToVitals(context),
                                    color: primaryColor,
                                    delay: 0,
                                  ),
                                  _buildAnimatedVitalCard(
                                    context,
                                    title: 'Temperature',
                                    value: _tempC != null
                                        ? '${_tempC!.toStringAsFixed(1)}°C'
                                        : '—',
                                    icon: Icons.thermostat_outlined,
                                    onTap: () => _navigateToVitals(context),
                                    color: primaryColor,
                                    delay: 100,
                                  ),
                                  _buildAnimatedVitalCard(
                                    context,
                                    title: 'Heart Rate',
                                    value: _heartRate != null
                                        ? '${_heartRate!} bpm'
                                        : '—',
                                    icon: Icons.favorite_outline,
                                    onTap: () => _navigateToVitals(context),
                                    color: primaryColor,
                                    delay: 200,
                                  ),
                                  _buildAnimatedVitalCard(
                                    context,
                                    title: 'Respiratory',
                                    value: _respRate != null
                                        ? '${_respRate!} rpm'
                                        : '—',
                                    icon: Icons.air_outlined,
                                    onTap: () => _navigateToVitals(context),
                                    color: primaryColor,
                                    delay: 300,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Mood
                              _buildSectionTitle(
                                'How are you feeling today?',
                                animation: _controller,
                              ),
                              SlideTransition(
                                position: _slideAnimation,
                                child: _buildMoodSelector(
                                  context,
                                  primaryColor,
                                ),
                              ),

                              const SizedBox(height: 24),

                              _buildSectionTitle(
                                'Health Trackers',
                                animation: _controller,
                              ),
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 2,
                                childAspectRatio: 1.3,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                children: [
                                  _buildAnimatedTrackerCard(
                                    context,
                                    title: 'Pain & Bleeding',
                                    icon: Icons.healing_outlined,
                                    onTap: () =>
                                        _navigateToPainTracker(context),
                                    color: primaryColor,
                                    delay: 0,
                                  ),
                                  _buildAnimatedTrackerCard(
                                    context,
                                    title: 'Sleep & Meals',
                                    icon: Icons.local_dining_outlined,
                                    onTap: () => _navigateToWellness(context),
                                    color: primaryColor,
                                    delay: 100,
                                  ),
                                  _buildAnimatedTrackerCard(
                                    context,
                                    title: 'Medications',
                                    icon: Icons.medical_services_outlined,
                                    onTap: () =>
                                        _navigateToMedications(context),
                                    color: primaryColor,
                                    delay: 200,
                                  ),
                                  _buildAnimatedTrackerCard(
                                    context,
                                    title: 'Mental Health',
                                    icon: Icons.psychology_outlined,
                                    onTap: () =>
                                        _navigateToMoodTracker(context),
                                    color: primaryColor,
                                    delay: 300,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Checklist
                              _buildSectionTitle(
                                'Today\'s Checklist',
                                animation: _controller,
                              ),
                              ...todaysChecklist.entries.map(
                                (entry) => _buildAnimatedChecklistItem(
                                  context,
                                  key: entry.key,
                                  value: entry.value,
                                  color: primaryColor,
                                  index: todaysChecklist.keys.toList().indexOf(
                                    entry.key,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }

  // Navigation
  void _navigateToVitals(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VitalsInputScreen(
          onSave: (bpSys, bpDia, tempC, hr, rr) async {
            await _saveField('vitals', {
              'bpSys': bpSys,
              'bpDia': bpDia,
              'tempC': tempC,
              'heartRate': hr,
              'respRate': rr,
            });
          },
        ),
        settings: const RouteSettings(name: '/vitals'),
      ),
    );
    _refreshVitalsFromFirestore();
  }

  void _navigateToMoodTracker(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MoodMentalHealthScreen(),
        settings: const RouteSettings(name: '/mood'),
      ),
    );
  }

  Future<String> _ensureTodayCheckin() async {
    if (_uid == null) {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Please sign in first.');
      _uid = user.uid;
    }

    final docRef = _db.collection('healthCheckins').doc(_docId);
    final snap = await docRef.get();

    if (!snap.exists) {
      await docRef.set({
        'userId': _uid,
        'dateId': _dayId,
        'mood': selectedMood,
        'checklist': todaysChecklist,
        'vitals': {
          'bpSys': _bpSys,
          'bpDia': _bpDia,
          'tempC': _tempC,
          'heartRate': _heartRate,
          'respRate': _respRate,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    return _docId;
  }

  void _navigateToPainTracker(BuildContext context) async {
    try {
      final checkinId = await _ensureTodayCheckin();
      if (!mounted) return;
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PainBleedingScreen(checkinId: checkinId),
          settings: const RouteSettings(name: '/pain'),
        ),
      );
    } catch (e) {
      _snack('Unable to open Pain & Bleeding: $e', error: true);
    }
  }

  void _navigateToWellness(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SleepMealsFluidsScreen(),
        settings: const RouteSettings(name: '/wellness'),
      ),
    );
  }

  void _navigateToMedications(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedicationsRemindersScreen(),
        settings: const RouteSettings(name: '/medications'),
      ),
    );
  }

  // Widgets
  Widget _buildWelcomeHeader(BuildContext context) {
    return PBMCTheme.glassCard(
      context: context,
      padding: const EdgeInsets.all(20),
      margin: EdgeInsets.zero,
      blur: 20,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [PBMCTheme.primaryColor, PBMCTheme.secondaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: PBMCTheme.primaryColor.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.health_and_safety_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hello there! 👋',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.motherTextPrimary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: PBMCTheme.motherTextSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('EEEE, MMMM d').format(DateTime.now()),
                      style: TextStyle(
                        fontSize: 14,
                        color: PBMCTheme.motherTextSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedVitalCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    required int delay,
  }) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(
                0.1 + (delay / 1000),
                1.0,
                curve: Curves.easeOutBack,
              ),
            ),
          ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(0.1 + (delay / 1000), 1.0, curve: Curves.easeIn),
          ),
        ),
        child: _buildVitalCard(
          context,
          title: title,
          value: value,
          icon: icon,
          onTap: onTap,
          color: color,
        ),
      ),
    );
  }

  Widget _buildVitalCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    final hasValue = value != '—';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.15), color.withOpacity(0.08)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color, color.withOpacity(0.7)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: PBMCTheme.motherTextPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PBMCTheme.motherTextPrimary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: hasValue
                      ? PBMCTheme.motherTextPrimary
                      : PBMCTheme.motherTextSecondary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              if (hasValue)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: 0.75,
                    backgroundColor: PBMCTheme.motherTextPrimary.withOpacity(
                      0.2,
                    ),
                    color: PBMCTheme.motherTextPrimary,
                    minHeight: 5,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedTrackerCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    required int delay,
  }) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(
                0.2 + (delay / 1000),
                1.0,
                curve: Curves.easeOutBack,
              ),
            ),
          ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(0.2 + (delay / 1000), 1.0, curve: Curves.easeIn),
          ),
        ),
        child: _buildTrackerCard(
          context,
          title: title,
          icon: icon,
          onTap: onTap,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTrackerCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.2), color.withOpacity(0.1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.25),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.5),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Icon(icon, size: 32, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: PBMCTheme.motherTextPrimary,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(
    String title, {
    required AnimationController animation,
  }) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: animation,
          curve: const Interval(0.1, 0.3, curve: Curves.easeIn),
        ),
      ),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(-0.2, 0), end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.1, 0.3, curve: Curves.easeOut),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.motherTextPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMoodSelector(BuildContext context, Color activeColor) {
    return PBMCTheme.glassCard(
      padding: const EdgeInsets.all(14),
      margin: EdgeInsets.zero,
      blur: 12,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildMoodButton('😊', 'Happy', activeColor),
          _buildMoodButton('😌', 'Okay', activeColor),
          _buildMoodButton('😐', 'Neutral', activeColor),
          _buildMoodButton('😔', 'Sad', activeColor),
          _buildMoodButton('😥', 'Anxious', activeColor),
        ],
      ),
    );
  }

  Widget _buildMoodButton(String emoji, String label, Color activeColor) {
    return GestureDetector(
      onTap: () async {
        setState(() => selectedMood = label);
        await _saveMood(label);
      },
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selectedMood == label
                  ? activeColor.withOpacity(0.3)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedChecklistItem(
    BuildContext context, {
    required String key,
    required bool value,
    required Color color,
    required int index,
  }) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(
                0.3 + (index * 0.1),
                1.0,
                curve: Curves.easeOutBack,
              ),
            ),
          ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(0.3 + (index * 0.1), 1.0, curve: Curves.easeIn),
          ),
        ),
        child: _buildChecklistItem(key, value, color),
      ),
    );
  }

  Widget _buildChecklistItem(String key, bool value, Color color) {
    return PBMCTheme.glassCard(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        title: Text(
          key,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: PBMCTheme.motherTextPrimary,
          ),
        ),
        value: value,
        onChanged: (bool? newValue) async {
          setState(() {
            todaysChecklist[key] = newValue ?? false;
          });
          await _saveChecklist();
        },
        secondary: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.25), color.withOpacity(0.15)],
            ),
            shape: BoxShape.circle,
          ),
          child: _getChecklistIcon(key, color),
        ),
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: color,
        shape: RoundedRectangleBorder(borderRadius: PBMCTheme.smallRadius),
      ),
    );
  }

  Icon _getChecklistIcon(String key, Color color) {
    switch (key) {
      case 'Walked':
        return Icon(Icons.directions_walk, color: color);
      case 'Slept well':
        return Icon(Icons.bedtime_outlined, color: color);
      case 'Took meds':
        return Icon(Icons.medical_services_outlined, color: color);
      default:
        return Icon(Icons.check_circle_outline, color: color);
    }
  }
}

/// Bottom sheet for configuring daily health check-in reminders
class _ReminderSettingsSheet extends StatefulWidget {
  final bool enabled;
  final TimeOfDay time;
  final Future<void> Function(bool enabled, TimeOfDay time) onSave;

  const _ReminderSettingsSheet({
    required this.enabled,
    required this.time,
    required this.onSave,
  });

  @override
  State<_ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<_ReminderSettingsSheet> {
  late bool _enabled;
  late TimeOfDay _time;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _enabled = widget.enabled;
    _time = widget.time;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: PBMCTheme.motherPrimary,
              onPrimary: Colors.white,
              surface: PBMCTheme.motherDark,
              onSurface: PBMCTheme.motherTextPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(_enabled, _time);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        gradient: PBMCTheme.motherSideGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PBMCTheme.motherTextSecondary.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          PBMCTheme.motherPrimary,
                          PBMCTheme.motherSecondary,
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Reminder',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.motherTextPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Get reminded to log your daily health',
                          style: TextStyle(
                            fontSize: 14,
                            color: PBMCTheme.motherTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Enable toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: PBMCTheme.motherDark.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: PBMCTheme.motherPrimary.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.alarm, color: PBMCTheme.motherTextPrimary),
                        SizedBox(width: 12),
                        Text(
                          'Enable Daily Reminder',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: PBMCTheme.motherTextPrimary,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: _enabled,
                      onChanged: (value) => setState(() => _enabled = value),
                      activeColor: PBMCTheme.motherPrimary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Time picker
              AnimatedOpacity(
                opacity: _enabled ? 1.0 : 0.5,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: _enabled ? _pickTime : null,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: PBMCTheme.motherDark.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: PBMCTheme.motherPrimary.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              color: PBMCTheme.motherTextPrimary,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Reminder Time',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: PBMCTheme.motherTextPrimary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: PBMCTheme.motherPrimary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _time.format(context),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: PBMCTheme.motherPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.motherPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save Settings',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
