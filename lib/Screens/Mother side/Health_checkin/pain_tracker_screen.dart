import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../constants/pbmc_theme.dart';

class PainBleedingScreen extends StatefulWidget {
  final String checkinId;
  const PainBleedingScreen({super.key, required this.checkinId});

  @override
  State<PainBleedingScreen> createState() => _PainBleedingScreenState();
}

class _PainBleedingScreenState extends State<PainBleedingScreen>
    with SingleTickerProviderStateMixin {
  double _painLevel = 0;
  final List<String> _painAreas = [
    'Back',
    'Breast',
    'C-section',
    'Perineum',
    'Abdomen',
    'Head',
  ];
  final Map<String, bool> _selectedAreas = {};
  String? _bleedingType;
  String? _bleedingColor;
  final TextEditingController _commentsController = TextEditingController();

  final List<String> bleedingTypes = ['None', 'Light', 'Moderate', 'Heavy'];
  final List<String> bleedingColors = ['Red', 'Brown', 'Yellowish', 'Other'];
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _loadingToday = true;
  bool _saving = false;
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    for (var a in _painAreas) {
      _selectedAreas[a] = false;
    }

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutQuart,
          ),
        );
    _animationController.forward();

    _prefillToday();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  DateTime _todayMidnight() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String _todayId() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  String _formatDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  CollectionReference<Map<String, dynamic>> get _subcoll => _db
      .collection('healthCheckins')
      .doc(widget.checkinId)
      .collection('pain_and_bleeding');

  Future<void> _prefillToday() async {
    try {
      setState(() => _loadingToday = true);
      final user = _auth.currentUser;
      if (user == null) return;

      final doc = await _subcoll.doc(_todayId()).get();
      if (doc.exists) {
        final d = doc.data()!;
        setState(() {
          _painLevel = (d['painLevel'] as num? ?? 0).toDouble();
          final savedAreas = List<String>.from(d['painAreas'] ?? <String>[]);
          for (final a in _painAreas) {
            _selectedAreas[a] = savedAreas.contains(a);
          }
          _bleedingType = d['bleedingType'] as String?;
          _bleedingColor = d['bleedingColor'] as String?;
          _commentsController.text = (d['comments'] ?? '') as String;
        });
      }
    } catch (e) {
      debugPrint('Prefill error (subcollection): $e');
    } finally {
      if (mounted) setState(() => _loadingToday = false);
    }
  }

  void _openHistory() {
    final user = _auth.currentUser;
    if (user == null) {
      _showErrorSnackBar('Please sign in to view history.');
      return;
    }

    final thirtyDaysAgo = _todayMidnight().subtract(const Duration(days: 30));
    final stream = _subcoll
        .where('uid', isEqualTo: user.uid)
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(thirtyDaysAgo),
        )
        .limit(30)
        .snapshots();

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? PBMCTheme.cardColor
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(
              top: 8,
              left: 12,
              right: 12,
              bottom: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: PBMCTheme.motherPrimary.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pain & Bleeding History (Last 30 days)',
                  style: TextStyle(
                    color: PBMCTheme.motherTextPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: stream,
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snap.hasError) {
                        return Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Failed to load history: ${snap.error}',
                            style: TextStyle(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                          ),
                        );
                      }
                      final docs = snap.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No entries in the last 30 days.',
                            style: TextStyle(
                              color: PBMCTheme.motherTextPrimary,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => Divider(
                          color: PBMCTheme.motherPrimary.withOpacity(0.2),
                          height: 1,
                        ),
                        itemBuilder: (context, i) {
                          final d = docs[i].data();
                          final day =
                              (d['date'] as Timestamp?)?.toDate() ??
                              DateTime.now();
                          final pain = (d['painLevel'] as num? ?? 0).toInt();
                          final type = (d['bleedingType'] ?? 'None') as String;
                          final color = (d['bleedingColor'] as String?);

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: PBMCTheme.motherCardLight,
                              child: Text(
                                pain.toString(),
                                style: TextStyle(
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              _formatDay(day),
                              style: TextStyle(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                            subtitle: Text(
                              'Bleeding: $type${color != null ? ' • $color' : ''}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Icon(
                              Icons.chevron_right,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                            onTap: () {
                              final savedAreas = List<String>.from(
                                d['painAreas'] ?? <String>[],
                              );
                              setState(() {
                                _painLevel = (d['painLevel'] as num? ?? 0)
                                    .toDouble();
                                for (final a in _painAreas) {
                                  _selectedAreas[a] = savedAreas.contains(a);
                                }
                                _bleedingType = d['bleedingType'] as String?;
                                _bleedingColor = d['bleedingColor'] as String?;
                                _commentsController.text =
                                    (d['comments'] ?? '') as String;
                              });
                              Navigator.of(context).pop();
                              _showSuccessSnackBar(
                                message: 'Loaded entry for ${_formatDay(day)}',
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---- Save/Upsert into subcollection ----
  Future<void> _saveEntry() async {
    final selectedAreas = _selectedAreas.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    if (_bleedingType != null &&
        _bleedingType != 'None' &&
        _bleedingColor == null) {
      _showErrorSnackBar('Please select bleeding color');
      return;
    }
    if (_saving) return;

    try {
      setState(() => _saving = true);

      final user = _auth.currentUser;
      if (user == null) {
        _showErrorSnackBar('Please sign in to save your entry.');
        return;
      }

      final today = _todayMidnight();
      final id = _todayId();

      final data = {
        'uid': user.uid,
        'date': Timestamp.fromDate(today),
        'painLevel': _painLevel.round(),
        'painAreas': selectedAreas,
        'bleedingType': _bleedingType ?? 'None',
        'bleedingColor': _bleedingColor, // nullable when None
        'comments': _commentsController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _subcoll.doc(id).set({
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _showSuccessSnackBar(message: 'Entry saved successfully');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showErrorSnackBar('Save failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---- UI ----
  @override
  Widget build(BuildContext context) {
    final whiteTextStyle = TextStyle(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black87,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Pain & Bleeding (Subcollection)',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PBMCTheme.cardColor
            : Colors.white,
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.history), onPressed: _openHistory),
        ],
      ),
      body: PBMCTheme.buildBackground(
        child: _loadingToday
            ? const Center(child: CircularProgressIndicator())
            : FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader(
                          icon: Icons.emoji_emotions_outlined,
                          title: 'Pain Level',
                          subtitle:
                              'Rate your pain from 0 (no pain) to 10 (severe pain)',
                        ),
                        const SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: PBMCTheme.primaryColor,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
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
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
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
                                    activeTrackColor:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black87,
                                    inactiveTrackColor: Colors.white
                                        .withOpacity(0.3),
                                    thumbColor:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black87,
                                    overlayColor: Colors.white.withOpacity(0.1),
                                    trackHeight: 6,
                                    thumbShape: const RoundSliderThumbShape(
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
                                    onChanged: (v) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _painLevel = v);
                                    },
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('0', style: whiteTextStyle),
                                      Text(
                                        '10',
                                        style: whiteTextStyle.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        _buildSectionHeader(
                          icon: Icons.medical_services_outlined,
                          title: 'Pain Area(s)',
                          subtitle: 'Select all areas where you feel pain',
                        ),
                        const SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: PBMCTheme.primaryColor,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _painAreas.map((area) {
                                final isSelected =
                                    _selectedAreas[area] ?? false;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeInOut,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: isSelected
                                        ? const [
                                            BoxShadow(
                                              color: Colors.black,
                                              blurRadius: 8,
                                              offset: Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: FilterChip(
                                    label: Text(
                                      area,
                                      style: const TextStyle(
                                        color: Colors.black,
                                      ),
                                    ),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      HapticFeedback.lightImpact();
                                      setState(
                                        () => _selectedAreas[area] = selected,
                                      );
                                    },
                                    selectedColor: Colors.black.withOpacity(
                                      0.2,
                                    ),
                                    checkmarkColor: Colors.black,
                                    shape: StadiumBorder(
                                      side: BorderSide(
                                        color: isSelected
                                            ? Colors.black
                                            : Colors.black.withOpacity(0.5),
                                        width: isSelected ? 1.5 : 1,
                                      ),
                                    ),
                                    avatar: isSelected
                                        ? Icon(
                                            Icons.check,
                                            size: 18,
                                            color:
                                                Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? Colors.white
                                                : Colors.black87,
                                          )
                                        : null,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        _buildSectionHeader(
                          icon: Icons.opacity,
                          title: 'Bleeding Type',
                          subtitle:
                              'Select the type of bleeding you\'re experiencing',
                        ),
                        const SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: PBMCTheme.primaryColor,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: bleedingTypes.map((type) {
                                  final isSelected = _bleedingType == type;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(
                                        type,
                                        style: const TextStyle(
                                          color: Colors.black,
                                        ),
                                      ),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        HapticFeedback.lightImpact();
                                        setState(() {
                                          _bleedingType = selected
                                              ? type
                                              : null;
                                          if (type == 'None')
                                            _bleedingColor = null;
                                        });
                                      },
                                      selectedColor: Colors.white.withOpacity(
                                        0.2,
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
                                          ? Icon(
                                              Icons.check,
                                              size: 18,
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? Colors.white
                                                  : Colors.black87,
                                            )
                                          : null,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),

                        if (_bleedingType != null &&
                            _bleedingType != 'None') ...[
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            icon: Icons.palette_outlined,
                            title: 'Bleeding Color',
                            subtitle: 'Select the color of the bleeding',
                          ),
                          const SizedBox(height: 8),
                          Card(
                            margin: EdgeInsets.zero,
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            color: PBMCTheme.primaryColor,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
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
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                    borderSide: BorderSide(
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black87,
                                      width: 1.5,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.color_lens_outlined,
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                  hintText: 'Select color',
                                  hintStyle: TextStyle(
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                                hint: const Text(
                                  'Select color',
                                  style: TextStyle(color: Colors.black),
                                ),
                                items: bleedingColors.map((color) {
                                  Color? colorValue;
                                  if (color == 'Red') colorValue = Colors.red;
                                  if (color == 'Brown')
                                    colorValue = Colors.brown;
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
                                            margin: const EdgeInsets.only(
                                              right: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorValue,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        const SizedBox(width: 4),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) =>
                                    setState(() => _bleedingColor = v),
                                style: TextStyle(
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                                dropdownColor: PBMCTheme.primaryColor,
                                borderRadius: BorderRadius.circular(12),
                                icon: Icon(
                                  Icons.arrow_drop_down,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        _buildSectionHeader(
                          icon: Icons.notes_outlined,
                          title: 'Additional Comments',
                          subtitle: 'Add any notes about your symptoms',
                        ),
                        const SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: PBMCTheme.primaryColor,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: TextField(
                              controller: _commentsController,
                              maxLines: 4,
                              style: TextStyle(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                              decoration: InputDecoration(
                                hintText: 'E.g. Pain worsens when standing...',
                                hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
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
                                    color: Colors.white.withOpacity(0.5),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                  borderSide: BorderSide(
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black87,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Save button
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          margin: const EdgeInsets.symmetric(horizontal: 40),
                          child: ElevatedButton(
                            onPressed: _saving ? null : _saveEntry,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                              foregroundColor: PBMCTheme.primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 4,
                              shadowColor: Colors.black.withOpacity(0.2),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _saving
                                      ? Icons.more_horiz
                                      : Icons.save_outlined,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _saving ? 'Saving...' : 'Save Entry',
                                  style: const TextStyle(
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

  // ---- Shared UI bits ----
  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final whiteTextStyle = TextStyle(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black87,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: whiteTextStyle.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: whiteTextStyle.copyWith(fontSize: 14, color: Colors.white70),
        ),
      ],
    );
  }

  // ---- Snackbars ----
  void _showSuccessSnackBar({String message = 'Saved successfully'}) {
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
            const SizedBox(width: 8),
            Text(
              message,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: PBMCTheme.primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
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
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                ),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.red,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
