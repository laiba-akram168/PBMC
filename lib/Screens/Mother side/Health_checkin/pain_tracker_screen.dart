import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class PainBleedingTracker extends StatefulWidget {
  @override
  _PainBleedingTrackerState createState() => _PainBleedingTrackerState();
}

class _PainBleedingTrackerState extends State<PainBleedingTracker>
    with SingleTickerProviderStateMixin {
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

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    for (var area in _painAreas) {
      _selectedAreas[area] = false;
    }

    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutQuart,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final whiteTextStyle = TextStyle(color: Colors.white);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pain & Bleeding Tracker',
            style: whiteTextStyle.copyWith(fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        backgroundColor: PBMCTheme.cardColor,
        centerTitle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(2)),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pain Level Section
                  _buildSectionHeader(
                    icon: Icons.emoji_emotions_outlined,
                    title: 'Pain Level',
                    subtitle: 'Rate your pain from 0 (no pain) to 10 (severe pain)',
                  ),
                  SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: PBMCTheme.primaryColor,
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.1),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: Duration(milliseconds: 300),
                                child: Text(
                                  _painLevel.round().toString(),
                                  key: ValueKey(_painLevel.round()),
                                  style: whiteTextStyle.copyWith(
                                    fontSize: 42,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.white,
                              inactiveTrackColor: Colors.white.withOpacity(0.3),
                              thumbColor: Colors.white,
                              overlayColor: Colors.white.withOpacity(0.1),
                              trackHeight: 6,
                              thumbShape: RoundSliderThumbShape(
                                enabledThumbRadius: 12,
                                elevation: 4,
                              ),
                            ),
                            child: Slider(
                              value: _painLevel,
                              min: 0,
                              max: 10,
                              divisions: 10,
                              label: _painLevel.round().toString(),
                              onChanged: (value) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _painLevel = value;
                                });
                              },
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('0', style: whiteTextStyle),
                                Text('10',
                                    style: whiteTextStyle.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    )),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 24),

                  // Pain Area Section
                  _buildSectionHeader(
                    icon: Icons.medical_services_outlined,
                    title: 'Pain Area(s)',
                    subtitle: 'Select all areas where you feel pain',
                  ),
                  SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: PBMCTheme.primaryColor,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _painAreas.map((area) {
                          final isSelected = _selectedAreas[area] ?? false;
                          return AnimatedContainer(
                            duration: Duration(milliseconds: 200),
                            curve: Curves.easeInOut,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: isSelected
                                  ? [
                                BoxShadow(
                                  color: Colors.black,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                )
                              ]
                                  : null,
                            ),
                            child: FilterChip(
                              label: Text(area, style: TextStyle(color:Colors.black)),
                              selected: isSelected,
                              onSelected: (selected) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _selectedAreas[area] = selected;
                                });
                              },
                              selectedColor: Colors.black.withOpacity(0.2),
                              checkmarkColor: Colors.black,
                              labelStyle: whiteTextStyle.copyWith(
                                fontWeight: isSelected ? FontWeight.bold : null,
                              ),
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: isSelected
                                      ? Colors.black
                                      : Colors.black.withOpacity(0.5),
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              avatar: isSelected
                                  ? Icon(Icons.check,
                                  size: 18, color: Colors.white)
                                  : null,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  SizedBox(height: 24),

                  // Bleeding Type Section
                  _buildSectionHeader(
                    icon: Icons.opacity,
                    title: 'Bleeding Type',
                    subtitle: 'Select the type of bleeding you\'re experiencing',
                  ),
                  SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: PBMCTheme.primaryColor,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: bleedingTypes.map((type) {
                            final isSelected = _bleedingType == type;
                            return Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(type, style: TextStyle(color:Colors.black)),
                                selected: isSelected,
                                onSelected: (selected) {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    _bleedingType = selected ? type : null;
                                    if (type == 'None') _bleedingColor = null;
                                  });
                                },
                                selectedColor: Colors.white.withOpacity(0.2),
                                labelStyle: whiteTextStyle.copyWith(
                                  fontWeight: isSelected ? FontWeight.bold : null,
                                ),
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.5),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                avatar: isSelected
                                    ? Icon(Icons.check,
                                    size: 18, color: Colors.white)
                                    : null,
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),


                  if (_bleedingType != null && _bleedingType != 'None')
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 24),
                        _buildSectionHeader(
                          icon: Icons.palette_outlined,
                          title: 'Bleeding Color',
                          subtitle: 'Select the color of the bleeding',
                        ),
                        SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: PBMCTheme.primaryColor,
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: DropdownButtonFormField<String>(
                              value: _bleedingColor,
                              decoration: InputDecoration(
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
                                    color: Colors.white.withOpacity(0.5),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                prefixIcon: Icon(Icons.color_lens_outlined,
                                    color: Colors.white),
                                hintText: 'Select color',
                                hintStyle: whiteTextStyle,
                              ),
                              hint: Text('Select color', style: TextStyle(color:Colors.black)),
                              items: bleedingColors.map((color) {
                                Color? colorValue;
                                if (color == 'Red') colorValue = Colors.red;
                                if (color == 'Brown') colorValue = Colors.brown;
                                if (color == 'Yellowish')
                                  colorValue = Colors.yellow[700];
                                return DropdownMenuItem(
                                  value: color,
                                  child: Row(
                                    children: [
                                      if (colorValue != null)
                                        Container(
                                          width: 16,
                                          height: 16,
                                          margin: EdgeInsets.only(right: 12),
                                          decoration: BoxDecoration(
                                            color: colorValue,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      Text(color, style: whiteTextStyle),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _bleedingColor = value;
                                });
                              },
                              style: whiteTextStyle,
                              dropdownColor: PBMCTheme.primaryColor,
                              borderRadius: BorderRadius.circular(12),
                              icon: Icon(Icons.arrow_drop_down,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),

                  SizedBox(height: 24),

                  // Comments Section
                  _buildSectionHeader(
                    icon: Icons.notes_outlined,
                    title: 'Additional Comments',
                    subtitle: 'Add any notes about your symptoms',
                  ),
                  SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: PBMCTheme.primaryColor,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: TextField(
                        controller: _commentsController,
                        maxLines: 4,
                        style: whiteTextStyle,
                        decoration: InputDecoration(
                          hintText: 'E.g. Pain worsens when standing...',
                          hintStyle: whiteTextStyle.copyWith(
                              color: Colors.white.withOpacity(0.7)),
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
                              color: Colors.white.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                          contentPadding: EdgeInsets.all(16),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 32),

                  // Save Button
                  AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    margin: EdgeInsets.symmetric(horizontal: 40),
                    child: ElevatedButton(
                      onPressed: _saveEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: PBMCTheme.primaryColor,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                        shadowColor: Colors.black.withOpacity(0.2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save_outlined, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Save Entry',
                            style: whiteTextStyle.copyWith(
                              fontWeight: FontWeight.bold,
                              color: PBMCTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final whiteTextStyle = TextStyle(color: Colors.white);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Colors.white),
            SizedBox(width: 8),
            Text(
              title,
              style: whiteTextStyle.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        SizedBox(height: 4),
        Text(
          subtitle,
          style: whiteTextStyle.copyWith(
            fontSize: 14,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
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
      _showErrorSnackBar('Please select bleeding color');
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

    _showSuccessSnackBar();
    Navigator.pop(context);
  }

  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('Entry saved successfully', style: TextStyle(color: Colors.white)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        backgroundColor: PBMCTheme.primaryColor,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: EdgeInsets.all(16),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 8),
            Text(message, style: TextStyle(color: Colors.white)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        backgroundColor: Colors.red,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: EdgeInsets.all(16),
        duration: Duration(seconds: 2),
      ),
    );
  }
}