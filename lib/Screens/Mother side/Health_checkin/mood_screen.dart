import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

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

  final List<String> questions = [
    "I've felt happy and content",
    "I've been able to cope with daily tasks",
    "I've had support when needed",
    "I've felt anxious or worried",
    "I've had troubling thoughts"
  ];

  final List<Map<String, dynamic>> moodOptions = [
    {'emoji': '😊', 'label': 'Happy', 'color': Colors.green, 'icon': Icons.emoji_emotions},
    {'emoji': '😌', 'label': 'Okay', 'color': Colors.lightGreen, 'icon': Icons.thumb_up},
    {'emoji': '😐', 'label': 'Neutral', 'color': Colors.amber, 'icon': Icons.remove_circle_outline},
    {'emoji': '😔', 'label': 'Sad', 'color': Colors.blue, 'icon': Icons.sentiment_dissatisfied},
    {'emoji': '😥', 'label': 'Anxious', 'color': Colors.purple, 'icon': Icons.psychology},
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
        ));

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(0.2, 1.0, curve: Curves.easeOutBack),
        ));

    // Initialize color animation without theme reference
    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: Colors.blue.withOpacity(0.05), // Default color, will be updated in didChangeDependencies
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Update color animation with theme now that context is safe to use
    _colorAnimation = ColorTween(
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
      backgroundColor:PBMCTheme.cardColor,
        title: Text('Mood & Mental Health',style: TextStyle(color:Colors.white),),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.insights),
            onPressed: () {
              // TODO: Navigate to trends screen
            },
          ),
        ],
      ),
      body:  PBMCTheme.buildBackground(
        child:Container(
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
    ));
  }

  Widget _buildMoodSection(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How are you feeling today?',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
          ),
        ),
        SizedBox(height: 16),
        Container(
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

  Widget _buildMoodOption(String emoji, String label, Color color, IconData icon, ThemeData theme) {
    bool isSelected = selectedMood == label;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          selectedMood = isSelected ? null : label;
        });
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
            Text(label,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weekly Mental Health Check',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Rate how you felt this week (1 = Strongly Disagree, 5 = Strongly Agree)',
          style:TextStyle(
    color: Colors.white
    )
          ),
        SizedBox(height: 16),
        ...List.generate(questions.length, (index) =>
            _buildQuestionItem(index, theme),
        ),
      ],
    );
  }

  Widget _buildQuestionItem(int index, ThemeData theme) {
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
                    color: Colors.white,
                  )
              ),
              ),
              SizedBox(width: 8),
              Container(
                width: 180,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: theme.primaryColor,
                    inactiveTrackColor: theme.disabledColor,
                    thumbColor: theme.primaryColor,
                    overlayColor: theme.primaryColor.withOpacity(0.2),
                    valueIndicatorColor: theme.primaryColor,
                    showValueIndicator: ShowValueIndicator.always,
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: questionRatings[index]?.toDouble() ?? 3.0,
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: questionRatings[index]?.toString() ?? '3',
                    onChanged: (value) {
                      setState(() {
                        questionRatings[index] = value.round();
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [1, 2, 3, 4, 5].map((num) =>
                AnimatedContainer(
                  duration: Duration(milliseconds: 200),
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: num == (questionRatings[index] ?? 3)
                        ? theme.primaryColor.withOpacity(0.1)
                        : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Text(num.toString(),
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
            ).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Additional Notes (Optional)',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
          ),
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: PBMCTheme.accentColor,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: TextField(
            controller: noteController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Write any additional thoughts...',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            style: theme.textTheme.bodyMedium,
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
          backgroundColor: colors.surfaceVariant,
          textColor: colors.onSurfaceVariant,
          icon: Icons.close,
        ),
        AnimatedButton(
          onTap: _submitForm,
          child: Text('Submit'),
          backgroundColor: PBMCTheme.primaryColor,
          textColor: colors.onPrimary,
          icon: Icons.check,
        ),
      ],
    );
  }

  void _submitForm() {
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

    // TODO: Save data to database
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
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
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
    _elevationAnimation = Tween<double>(begin: 6, end: 2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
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
                    Icon(widget.icon,
                      size: 20,
                      color: widget.textColor ,
                    ),
                  if (widget.icon != null) SizedBox(width: 8),
                  DefaultTextStyle(
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: widget.textColor ,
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
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );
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
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: widget.child,
          ),
        );
      },
    );
  }
}