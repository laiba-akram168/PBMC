import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MoodMentalHealthScreen extends StatefulWidget {
  @override
  _MoodMentalHealthScreenState createState() => _MoodMentalHealthScreenState();
}

class _MoodMentalHealthScreenState extends State<MoodMentalHealthScreen>
    with SingleTickerProviderStateMixin {
  String? selectedMood;
  List<int?> questionRatings = List.filled(5, null);
  TextEditingController noteController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late Animation<Color?> _colorAnimation;
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  bool _loadingToday = true;
  bool _saving = false;

  final List<String> questions = [
    "I've felt happy and content",
    "I've been able to cope with daily tasks",
    "I've had support when needed",
    "I've felt anxious or worried", // negative
    "I've had troubling thoughts", // negative
  ];

  final List<Map<String, dynamic>> moodOptions = [
    {
      'emoji': '😊',
      'label': 'Happy',
      'color': Colors.green,
      'icon': Icons.emoji_emotions,
    },
    {
      'emoji': '😌',
      'label': 'Okay',
      'color': Colors.lightGreen,
      'icon': Icons.thumb_up,
    },
    {
      'emoji': '😐',
      'label': 'Neutral',
      'color': Colors.amber,
      'icon': Icons.remove_circle_outline,
    },
    {
      'emoji': '😔',
      'label': 'Sad',
      'color': Colors.blue,
      'icon': Icons.sentiment_dissatisfied,
    },
    {
      'emoji': '😥',
      'label': 'Anxious',
      'color': Colors.purple,
      'icon': Icons.psychology,
    },
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200),
    );
    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.2), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Interval(0.2, 1.0, curve: Curves.easeOutBack),
          ),
        );
    _colorAnimation =
        ColorTween(
          begin: Colors.transparent,
          end: Colors.blue.withOpacity(0.05),
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );
    _animationController.forward();

    _prefillToday();
  }

  String _todayId() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  CollectionReference<Map<String, dynamic>> _moodsColl(String uid) =>
      _db.collection('healthCheckins').doc(uid).collection('moods');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _colorAnimation =
        ColorTween(
          begin: Colors.transparent,
          end: Theme.of(context).primaryColor.withOpacity(0.05),
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );
  }

  @override
  void dispose() {
    _animationController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _prefillToday() async {
    try {
      setState(() => _loadingToday = true);
      final user = _auth.currentUser;
      if (user == null) return;

      final doc = await _moodsColl(user.uid).doc(_todayId()).get();
      if (doc.exists) {
        final d = doc.data()!;
        setState(() {
          selectedMood = (d['mood'] ?? '') as String?;
          final list = (d['ratings'] as List<dynamic>? ?? [])
              .map((e) => (e as num?)?.toInt())
              .toList();
          if (list.length == 5) questionRatings = List<int?>.from(list);
          noteController.text = (d['notes'] ?? '') as String;
        });
      }
    } catch (e) {
      debugPrint('Prefill error (mental): $e');
    } finally {
      if (mounted) setState(() => _loadingToday = false);
    }
  }

  Future<void> _submitForm() async {
    if (selectedMood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select your mood'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    if (_saving) return;

    try {
      setState(() => _saving = true);

      final ratings = List<int>.generate(5, (i) => questionRatings[i] ?? 3);
      final user = _auth.currentUser;
      if (user == null) throw Exception('Please sign in first');

      final todayMidnight = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      final id = _todayId();
      final analytics = _computeScoreAndRisk();

      final ref = _moodsColl(user.uid).doc(id);

      await ref.set({
        'mood': selectedMood,
        'ratings': ratings,
        'notes': noteController.text.trim(),
        'score': analytics['score'],
        'riskLevel': analytics['risk'],
        'date': Timestamp.fromDate(todayMidnight),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        // set() will overwrite; server keeps first write time if you prefer use set(..., SetOptions(merge: true))
      }, SetOptions(merge: true));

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
              SizedBox(width: 8),
              Text('Mood and mental health data saved'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: Theme.of(context).primaryColor,
          duration: Duration(seconds: 2),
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
              const SizedBox(width: 8),
              Expanded(child: Text('Save failed: ${e.toString()}')),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic> _computeScoreAndRisk() {
    final r = questionRatings.map((e) => e ?? 3).toList();
    final positives = r[0] + r[1] + r[2];
    final negatives = (6 - r[3]) + (6 - r[4]);
    final score = positives + negatives; // 0..25
    String risk;
    if (score >= 20) {
      risk = 'low';
    } else if (score >= 14) {
      risk = 'moderate';
    } else {
      risk = 'high';
    }
    return {'score': score, 'risk': risk};
  }

  // ⬇️ UI
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PBMCTheme.cardColor
            : Colors.white,
        title: Text(
          'Mood & Mental Health',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
        ),
        actions: [IconButton(icon: Icon(Icons.insights), onPressed: () {})],
      ),
      body: PBMCTheme.buildBackground(
        context: context,
        child: _loadingToday
            ? const Center(child: CircularProgressIndicator())
            : Container(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMoodSection(theme, colors),
                          SizedBox(height: 32),
                          _buildQuestionnaireSection(theme),
                          SizedBox(height: 24),
                          _buildNotesSection(theme),
                          SizedBox(height: 32),
                          _buildActionButtons(theme, colors),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildMoodSection(ThemeData theme, ColorScheme colors) {
    /* unchanged UI */
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How are you feeling today?',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: moodOptions.length,
            itemBuilder: (context, index) {
              final option = moodOptions[index];
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: _buildMoodOption(
                  option['emoji'],
                  option['label'],
                  option['color'],
                  option['icon'],
                  theme,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMoodOption(
    String emoji,
    String label,
    Color color,
    IconData icon,
    ThemeData theme,
  ) {
    /* unchanged UI */
    final isSelected = selectedMood == label;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => selectedMood = isSelected ? null : label);
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        width: 90,
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : theme.dividerColor,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.05),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (isSelected)
                  PulseAnimation(
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                Text(emoji, style: TextStyle(fontSize: 32)),
                if (!isSelected)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(icon, size: 16, color: color),
                  ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isSelected ? color : theme.textTheme.bodyMedium?.color,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionnaireSection(ThemeData theme) {
    /* unchanged UI */
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weekly Mental Health Check',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Rate how you felt this week (1 = Strongly Disagree, 5 = Strongly Agree)',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        SizedBox(height: 16),
        ...List.generate(
          questions.length,
          (index) => _buildQuestionItem(index, theme),
        ),
      ],
    );
  }

  Widget _buildQuestionItem(int index, ThemeData theme) {
    /* unchanged UI */
    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  questions[index],
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
              ),
              SizedBox(width: 8),
              SizedBox(
                width: 180,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: theme.primaryColor,
                    inactiveTrackColor: theme.disabledColor,
                    thumbColor: theme.primaryColor,
                    overlayColor: theme.primaryColor.withOpacity(0.2),
                    valueIndicatorColor: theme.primaryColor,
                    showValueIndicator: ShowValueIndicator.onDrag,
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: (questionRatings[index] ?? 3).toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: (questionRatings[index] ?? 3).toString(),
                    onChanged: (value) =>
                        setState(() => questionRatings[index] = value.round()),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [1, 2, 3, 4, 5]
                .map(
                  (num) => AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: num == (questionRatings[index] ?? 3)
                          ? theme.primaryColor.withOpacity(0.1)
                          : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      num.toString(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: num == (questionRatings[index] ?? 3)
                            ? theme.primaryColor
                            : theme.textTheme.bodyMedium?.color,
                        fontWeight: num == (questionRatings[index] ?? 3)
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesSection(ThemeData theme) {
    /* unchanged UI */
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Additional Notes (Optional)',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        SizedBox(height: 12),
        PBMCTheme.glassCard(
          padding: const EdgeInsets.all(16),
          margin: EdgeInsets.zero,
          child: TextField(
            controller: noteController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Write any additional thoughts...',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(ThemeData theme, ColorScheme colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        AnimatedButton(
          onTap: () => Navigator.pop(context),
          child: Text('Cancel'),
          backgroundColor: colors.surfaceContainerHighest,
          textColor: colors.onSurfaceVariant,
          icon: Icons.close,
        ),
        AnimatedButton(
          onTap: _submitForm,
          // ⬅️ saves to Firestore
          child: Text(_saving ? 'Saving...' : 'Submit'),
          backgroundColor: PBMCTheme.primaryColor,
          textColor: colors.onPrimary,
          icon: _saving ? Icons.more_horiz : Icons.check,
        ),
      ],
    );
  }
}

class AnimatedButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;

  const AnimatedButton({
    required this.child,
    required this.onTap,
    this.backgroundColor,
    this.textColor,
    this.icon,
  });
  @override
  _AnimatedButtonState createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _elevationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _elevationAnimation = Tween<double>(
      begin: 6,
      end: 2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        _controller.forward();
      },
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedBuilder(
          animation: _elevationAnimation,
          builder: (context, child) {
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: widget.backgroundColor ?? theme.primaryColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: theme.shadowColor.withOpacity(0.1),
                    blurRadius: _elevationAnimation.value,
                    offset: Offset(0, _elevationAnimation.value),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null)
                    Icon(widget.icon, size: 20, color: widget.textColor),
                  if (widget.icon != null) SizedBox(width: 8),
                  DefaultTextStyle(
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: widget.textColor,
                    ),
                    child: widget.child,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class PulseAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  const PulseAnimation({
    required this.child,
    this.duration = const Duration(milliseconds: 1500),
  });
  @override
  _PulseAnimationState createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<PulseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat(reverse: true);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _opacityAnimation = Tween<double>(
      begin: 0.6,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: Opacity(opacity: _opacityAnimation.value, child: widget.child),
      ),
    );
  }
}
