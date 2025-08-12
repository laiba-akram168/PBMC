import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class SleepMealsFluidsScreen extends StatefulWidget {
  @override
  _SleepMealsFluidsScreenState createState() => _SleepMealsFluidsScreenState();
}

class _SleepMealsFluidsScreenState extends State<SleepMealsFluidsScreen>
    with TickerProviderStateMixin {
  // Data variables
  double _sleepHours = 7.0;
  int _waterGlasses = 8;
  final Map<String, bool> _meals = {
    'Breakfast': false,
    'Lunch': false,
    'Dinner': false,
    'Snacks': false,
  };

  // Animation controllers
  late final AnimationController _screenAnimationController;
  late final AnimationController _sleepAnimationController;
  late final AnimationController _waterAnimationController;
  late final AnimationController _mealsAnimationController;

  // Animations
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _sleepScaleAnimation;
  late final Animation<double> _waterWaveAnimation;
  late final Animation<double> _mealsBounceAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize all controllers first
    _screenAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _sleepAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _waterAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _mealsAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    // Then initialize animations
    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _screenAnimationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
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

    _waterWaveAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _waterAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _mealsBounceAnimation = Tween(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(
        parent: _mealsAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    // Start animations
    _screenAnimationController.forward();
    _sleepAnimationController.repeat(reverse: true);
    _waterAnimationController.repeat();
  }

  @override
  void dispose() {
    _screenAnimationController.dispose();
    _sleepAnimationController.dispose();
    _waterAnimationController.dispose();
    _mealsAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Wellness'),
        elevation: 0,
        backgroundColor: PBMCTheme.cardColor,
        foregroundColor: PBMCTheme.accentColor
      ),
      body: PBMCTheme.buildBackground(
        child:Container(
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
                  _buildAnimatedWaterSection(theme, colors),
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
    ));
  }

  Widget _buildAnimatedSleepSection(ThemeData theme, ColorScheme colors) {
    return ScaleTransition(
      scale: _sleepScaleAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Sleep Tracker', theme, Icons.bedtime_outlined),
          Card(
            color: PBMCTheme.primaryColor,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.bedtime_outlined,
                          color: PBMCTheme.accentColor, size: 28),
                      SizedBox(width: 12),
                      Text(
                        '${_sleepHours.toStringAsFixed(1)} hours',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: PBMCTheme.accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor:PBMCTheme.accentColor,
                      inactiveTrackColor: PBMCTheme.secondaryLight,
                      thumbColor: colors.primary,
                      overlayColor: colors.primary.withOpacity(0.1),
                      valueIndicatorColor: colors.primary,
                      trackHeight: 8,
                      thumbShape: RoundSliderThumbShape(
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

  Widget _buildAnimatedWaterSection(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Hydration', theme, Icons.water_drop_outlined),
        AnimatedBuilder(
          animation: _waterWaveAnimation,
          builder: (context, child) {
            final waveValue = _waterWaveAnimation.value;
            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      PBMCTheme.primaryColor,
                     PBMCTheme.cardColor,
                    ],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.water_drop_outlined,
                              color: PBMCTheme.accentColor, size: 28),
                          SizedBox(width: 12),
                          Text(
                            '$_waterGlasses glasses',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: PBMCTheme.accentColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline),
                            color: PBMCTheme.accentColor,
                            iconSize: 32,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                if (_waterGlasses > 0) _waterGlasses--;
                              });
                            },
                          ),
                          SizedBox(width: 16),
                          Wrap(
                            spacing: 4,
                            children: List.generate(10, (index) =>
                                AnimatedSwitcher(
                                  duration: Duration(milliseconds: 300),
                                  transitionBuilder: (child, animation) {
                                    return ScaleTransition(
                                      scale: animation,
                                      child: child,
                                    );
                                  },
                                  child: _buildWaterGlass(
                                    index,
                                    waveValue,
                                    theme,
                                  ),
                                ),
                            ),
                          ),
                          SizedBox(width: 16),
                          IconButton(
                            icon: Icon(Icons.add_circle_outline),
                            color:PBMCTheme.accentColor,
                            iconSize: 32,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                if (_waterGlasses < 20) _waterGlasses++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWaterGlass(int index, double waveValue, ThemeData theme) {
    final isFilled = index < _waterGlasses;
    final waveOffset = (index % 3 == 0)
        ? waveValue * 2
        : (index % 2 == 0)
        ? -waveValue * 2
        : waveValue * 1.5;

    return Transform.translate(
      offset: Offset(0, -waveOffset),
      child: Icon(
        key: ValueKey('water-$index-${isFilled}'),
        isFilled ? Icons.local_drink : Icons.local_drink_outlined,
        color: isFilled
            ? Colors.white.withOpacity(0.8 + waveValue * 0.2)
            : Colors.blue.withOpacity(0.3),
        size: 16,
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
              children: _meals.entries.map((entry) =>
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _meals[entry.key] = !entry.value;
                      });
                      _mealsAnimationController.reset();
                      _mealsAnimationController.forward();
                    },
                    child: ScaleTransition(
                      scale: _mealsBounceAnimation,
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: theme.dividerColor.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          color: entry.value
                              ? colors.primary.withOpacity(0.05)
                              : PBMCTheme.cardColor,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              AnimatedSwitcher(
                                duration: Duration(milliseconds: 200),
                                child: Icon(
                                  key: ValueKey('meal-icon-${entry.key}-${entry.value}'),
                                  entry.value
                                      ? Icons.check_circle_outlined
                                      : Icons.radio_button_unchecked,
                                  color: entry.value
                                      ? colors.primary
                                      : Colors.white,
                                  size: 28,
                                ),
                              ),
                              SizedBox(width: 16),
                              Text(
                                entry.key,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white, // Always white text
                                ),
                              ),
                              Spacer(),
                              Icon(
                                Icons.restaurant_outlined,
                                color: entry.value
                                    ? colors.primary
                                    : Colors.white.withOpacity(0.8), // White with opacity
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedSaveButton(ThemeData theme, ColorScheme colors) {
    return Center(
      child: ElevatedButton(
        onPressed: () {
          HapticFeedback.mediumImpact();
          _saveData();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          padding: EdgeInsets.symmetric(horizontal: 40, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          shadowColor: colors.primary.withOpacity(0.3),
        ),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.save_alt, size: 24),
              SizedBox(width: 12),
              Text(
                'Save Wellness Data',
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
      padding: EdgeInsets.only(bottom: 12, left: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          SizedBox(width: 12),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _saveData() {
    final wellnessData = {
      'sleepHours': _sleepHours,
      'waterGlasses': _waterGlasses,
      'meals': _meals,
      'date': DateTime.now(),
    };

    // TODO: Implement actual save functionality
    print('Saving wellness data: $wellnessData');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('Wellness data saved successfully!'),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: Duration(seconds: 2),
        elevation: 6,
      ),
    );

    Navigator.pop(context);
  }
}