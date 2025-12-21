import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SleepMealsFluidsScreen extends StatefulWidget {
  @override
  _SleepMealsFluidsScreenState createState() => _SleepMealsFluidsScreenState();
}

class _SleepMealsFluidsScreenState extends State<SleepMealsFluidsScreen>
    with TickerProviderStateMixin {
  double _sleepHours = 7.0;
  final Map<String, bool> _meals = {
    'Breakfast': false,
    'Lunch': false,
    'Dinner': false,
    'Snacks': false,
  };
  bool _loadingToday = true;
  bool _saving = false;

  late final AnimationController _screenAnimationController;
  late final AnimationController _sleepAnimationController;
  late final AnimationController _mealsAnimationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _sleepScaleAnimation;
  late final Animation<double> _mealsBounceAnimation;
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String _todayDocId(DateTime now) => DateFormat('yyyy-MM-dd').format(now);
  CollectionReference<Map<String, dynamic>> _userWellnessColl(String uid) =>
      _db.collection('users').doc(uid).collection('wellness');

  @override
  void initState() {
    super.initState();

    _screenAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _sleepAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _mealsAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _screenAnimationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _screenAnimationController,
            curve: const Interval(0.2, 1.0, curve: Curves.elasticOut),
          ),
        );

    _sleepScaleAnimation = Tween(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(
        parent: _sleepAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _mealsBounceAnimation = Tween(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(
        parent: _mealsAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _screenAnimationController.forward();
    _sleepAnimationController.repeat(reverse: true);

    _prefillToday();
  }

  @override
  void dispose() {
    _screenAnimationController.dispose();
    _sleepAnimationController.dispose();
    _mealsAnimationController.dispose();
    super.dispose();
  }

  Future<void> _prefillToday() async {
    try {
      setState(() => _loadingToday = true);

      final user = _auth.currentUser;
      if (user == null) {
        return;
      }

      final id = _todayDocId(DateTime.now());
      final doc = await _userWellnessColl(
        user.uid,
      ).doc(id).get(const GetOptions());
      if (doc.exists) {
        final d = doc.data()!;
        final Map<String, bool> mealsMap = Map<String, bool>.from(
          d['meals'] ?? {},
        );
        setState(() {
          _sleepHours = (d['sleepHours'] ?? 0).toDouble();
          _meals
            ..clear()
            ..addAll({
              'Breakfast': mealsMap['Breakfast'] ?? false,
              'Lunch': mealsMap['Lunch'] ?? false,
              'Dinner': mealsMap['Dinner'] ?? false,
              'Snacks': mealsMap['Snacks'] ?? false,
            });
        });
      }
    } catch (e) {
      debugPrint('Prefill error: $e');
    } finally {
      if (mounted) setState(() => _loadingToday = false);
    }
  }

  Future<void> _saveData() async {
    if (_saving) return;

    try {
      setState(() => _saving = true);

      // Simple client-side validation
      if (_sleepHours < 0 || _sleepHours > 24) {
        throw Exception('Sleep hours must be between 0 and 24.');
      }

      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('Please sign in to save your wellness data.');
      }

      final now = DateTime.now();
      final id = _todayDocId(now);
      final ref = _userWellnessColl(user.uid).doc(id);

      await _db.runTransaction((txn) async {
        final snap = await txn.get(ref);
        final base = {
          'sleepHours': _sleepHours,
          'meals': _meals,
          'date': Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (snap.exists) {
          txn.update(ref, base);
        } else {
          txn.set(ref, {...base, 'createdAt': FieldValue.serverTimestamp()});
        }
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
              SizedBox(width: 12),
              Text('Wellness data saved successfully!'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          duration: const Duration(seconds: 2),
          elevation: 6,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('Save failed: ${e.toString()}')),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 3),
          elevation: 6,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ======================
  // UI
  // ======================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: PBMCTheme.motherPrimary.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.restaurant_menu,
                size: 20,
                color: PBMCTheme.motherPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Sleep & Meals',
              style: TextStyle(color: PBMCTheme.motherTextPrimary),
            ),
          ],
        ),
        elevation: 0,
        backgroundColor: PBMCTheme.motherCardLight,
        iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherCardGradient,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Mother Side Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: PBMCTheme.motherSideGradient,
            ),
          ),
          _loadingToday
            ? const Center(child: CircularProgressIndicator())
            : Container(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAnimatedSleepSection(theme, colors),
                          const SizedBox(height: 24),
                          _buildAnimatedMealsSection(theme, colors),
                          const SizedBox(height: 32),
                          _buildAnimatedSaveButton(theme, colors),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildAnimatedSleepSection(ThemeData theme, ColorScheme colors) {
    return ScaleTransition(
      scale: _sleepScaleAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Sleep Tracker', theme, Icons.bedtime_outlined),
          Card(
            color: PBMCTheme.motherCardLight,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bedtime_outlined,
                        color: PBMCTheme.motherPrimary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${_sleepHours.toStringAsFixed(1)} hours',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: PBMCTheme.motherTextPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: PBMCTheme.accentColor,
                      inactiveTrackColor: PBMCTheme.secondaryLight,
                      thumbColor: colors.primary,
                      overlayColor: colors.primary.withOpacity(0.1),
                      valueIndicatorColor: colors.primary,
                      trackHeight: 8,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 10,
                        elevation: 4,
                      ),
                    ),
                    child: Slider(
                      value: _sleepHours,
                      min: 0,
                      max: 12,
                      divisions: 24,
                      label: '${_sleepHours.toStringAsFixed(1)} hours',
                      onChanged: (value) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _sleepHours = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedMealsSection(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Meals Log', theme, Icons.restaurant_outlined),
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          color: PBMCTheme.cardColor,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: _meals.entries.map((entry) {
                final key = entry.key;
                final value = entry.value;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _meals[key] = !value;
                    });
                    _mealsAnimationController
                      ..reset()
                      ..forward();
                  },
                  child: ScaleTransition(
                    scale: _mealsBounceAnimation,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.dividerColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        color: value
                            ? colors.primary.withOpacity(0.05)
                            : PBMCTheme.cardColor,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Icon(
                                key: ValueKey('meal-icon-$key-$value'),
                                value
                                    ? Icons.check_circle_outlined
                                    : Icons.radio_button_unchecked,
                                color: value ? colors.primary : Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              key,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w500,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.restaurant_outlined,
                              color: value
                                  ? colors.primary
                                  : Colors.white.withOpacity(0.8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedSaveButton(ThemeData theme, ColorScheme colors) {
    return Center(
      child: ElevatedButton(
        onPressed: _saving
            ? null
            : () {
                HapticFeedback.mediumImpact();
                _saveData();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          shadowColor: colors.primary.withOpacity(0.3),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_saving) ...[
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
              ] else ...[
                const Icon(Icons.save_alt, size: 24),
                const SizedBox(width: 12),
              ],
              Text(
                _saving ? 'Saving...' : 'Save Wellness Data',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            size: 24,
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
