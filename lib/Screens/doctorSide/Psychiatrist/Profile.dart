import 'dart:ui';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../constants/pbmc_theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../Nutrition/Authentications/login.dart';

const String kCloudinaryCloudName = 'dnxnnhrag';
const String kCloudinaryUploadPreset = 'pbmc_unsigned';
const String kCloudinaryFolderRoot = 'doctor-profile';

class PsychiatristProfileScreen extends StatefulWidget {
  const PsychiatristProfileScreen({super.key});

  @override
  State<PsychiatristProfileScreen> createState() =>
      _PsychiatristProfileScreenState();
}

class _PsychiatristProfileScreenState extends State<PsychiatristProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  bool _uploadingPhoto = false;
  String? _doctorId;

  String _name = '';
  String _email = '';
  String _speciality = '';
  String _experience = '';
  String _photoUrl = '';
  String _education = '';
  double _fee = 0.0;

  final List<DayAvailability> _availability = [];

  final List<String> _days = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad));

    _loadProfile();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      _doctorId = user.uid;

      await _loadFromDoctors(_doctorId!);

      // Try loading from doctor-profiles first
      final profileSnap = await FirebaseFirestore.instance
          .collection('doctor-profiles')
          .doc(_doctorId)
          .get();

      if (profileSnap.exists) {
        final d = profileSnap.data()!;
        _education = (d['education'] ?? '') as String;

        // Handle fee from different field names
        final feeRaw = d['fee'] ?? d['consultationFee'];
        if (feeRaw is num) {
          _fee = feeRaw.toDouble();
        } else if (feeRaw is String) {
          _fee = double.tryParse(feeRaw) ?? 0.0;
        }

        final mirroredPhoto = _firstNonEmpty(d, const [
          'imageUrl',
          'photoUrl',
          'avatar',
          'profileImage',
          'profilePic',
        ]);
        if (mirroredPhoto.isNotEmpty) _photoUrl = mirroredPhoto;

        _availability.clear();
        final av = d['availability'];
        if (av is List) {
          for (final e in av) {
            if (e is Map<String, dynamic> && e['day'] is String) {
              _availability.add(DayAvailability.fromMap(e));
              continue;
            }
            if (e is Map && e['day'] is String) {
              final day = e['day'] as String;
              final rawSlots = (e['timeSlots'] is List)
                  ? List.from(e['timeSlots'])
                  : <dynamic>[];
              final slots = <TimeSlot>[];
              for (final rs in rawSlots) {
                if (rs is String) {
                  final parsed = _parseOldStringSlot(rs);
                  if (parsed != null) slots.add(parsed);
                } else if (rs is Map<String, dynamic> &&
                    rs.containsKey('start') &&
                    rs.containsKey('end')) {
                  slots.add(TimeSlot.fromMap(Map<String, dynamic>.from(rs)));
                }
              }
              _availability.add(DayAvailability(day: day, timeSlots: slots));
            } else if (e is String) {}
          }
        }
      } else {
        // Fallback to psychiatrist collection if doctor-profiles doesn't exist
        final psySnap = await FirebaseFirestore.instance
            .collection('psychiatrist')
            .doc(_doctorId)
            .get();

        if (psySnap.exists) {
          final d = psySnap.data()!;
          _education = (d['education'] ?? '') as String;
          _fee = (d['fee'] as num?)?.toDouble() ?? 0.0;

          final mirroredPhoto = _firstNonEmpty(d, const [
            'photoUrl',
            'imageUrl',
            'avatar',
            'profileImage',
            'profilePic',
          ]);
          if (mirroredPhoto.isNotEmpty) _photoUrl = mirroredPhoto;

          _availability.clear();
          final av = d['availability'];
          if (av is List) {
            for (final e in av) {
              if (e is Map<String, dynamic> && e['day'] is String) {
                _availability.add(DayAvailability.fromMap(e));
                continue;
              }
              if (e is Map && e['day'] is String) {
                final day = e['day'] as String;
                final rawSlots = (e['timeSlots'] is List)
                    ? List.from(e['timeSlots'])
                    : <dynamic>[];
                final slots = <TimeSlot>[];
                for (final rs in rawSlots) {
                  if (rs is String) {
                    final parsed = _parseOldStringSlot(rs);
                    if (parsed != null) slots.add(parsed);
                  } else if (rs is Map<String, dynamic> &&
                      rs.containsKey('start') &&
                      rs.containsKey('end')) {
                    slots.add(TimeSlot.fromMap(Map<String, dynamic>.from(rs)));
                  }
                }
                _availability.add(DayAvailability(day: day, timeSlots: slots));
              } else if (e is String) {}
            }
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _controller.forward();
      }
    }
  }

  TimeSlot? _parseOldStringSlot(String raw) {
    final s = raw.toLowerCase().replaceAll('–', '-');
    final parts = s.split('-').map((e) => e.trim()).toList();
    if (parts.length != 2) return null;

    TimeOfDay? _parse(String p) {
      final regex = RegExp(r'^(\d{1,2}):(\d{2})\s*([ap]m)?$');
      final m = regex.firstMatch(p);
      if (m == null) return null;
      final h = int.tryParse(m.group(1)!);
      final mnt = int.tryParse(m.group(2)!);
      final ap = m.group(3);
      if (h == null || mnt == null) return null;
      var hour = h % 12;
      if (ap == 'pm') hour += 12;

      return TimeOfDay(hour: hour, minute: mnt);
    }

    final st = _parse(parts[0]);
    final en = _parse(parts[1]);
    if (st == null || en == null) return null;

    return TimeSlot(start: st, end: en);
  }

  Future<void> _loadFromDoctors(String uid) async {
    final doctors = FirebaseFirestore.instance.collection('Doctors');

    DocumentSnapshot<Map<String, dynamic>>? doc;
    final byId = await doctors.doc(uid).get();
    if (byId.exists) {
      doc = byId;
    } else {
      final q = await doctors.where('doctorId', isEqualTo: uid).limit(1).get();
      if (q.docs.isNotEmpty) doc = q.docs.first;
    }

    if (doc != null && doc.exists) {
      final x = doc.data()!;
      _name = (x['name'] ?? x['displayName'] ?? '').toString();
      _email = (x['email'] ?? '').toString();
      _speciality =
          (x['specialty'] ?? x['speciality'] ?? x['specialization'] ?? '')
              .toString();

      final expRaw = x['experience'];
      if (expRaw is num) {
        _experience = '${expRaw.toString()} years';
      } else {
        _experience = (expRaw ?? '').toString();
      }

      _photoUrl = _firstNonEmpty(x, const [
        'photoUrl',
        'imageUrl',
        'photoURL',
        'profileImage',
        'profilePic',
        'avatar',
        'image',
      ]);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isSaving = true);
    try {
      // Save to psychiatrist collection
      await FirebaseFirestore.instance
          .collection('psychiatrist')
          .doc(_doctorId)
          .set({
            'name': _name,
            'email': _email,
            'speciality': _speciality,
            'experience': _experience,
            'photoUrl': _photoUrl,
            'education': _education,
            'fee': _fee,
            'availability': _availability.map((a) => a.toMap()).toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Save to doctor-profiles collection
      await FirebaseFirestore.instance
          .collection('doctor-profiles')
          .doc(_doctorId)
          .set({
            'bio': 'hey I am ${_name.split(' ').first}',
            'education': _education,
            'fee': _fee,
            'imageUrl': _photoUrl,
            'specialization': _speciality.isNotEmpty
                ? _speciality
                : 'Psychiatrist',
            'availability': _availability.map((a) => a.toMap()).toList(),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Also sync key fields to Doctors collection for consistency
      await FirebaseFirestore.instance
          .collection('Doctors')
          .doc(_doctorId)
          .set({
            'name': _name,
            'photoUrl': _photoUrl,
            'fee': _fee,
            'experience': _experience,
            'specialty': _speciality.isNotEmpty ? _speciality : 'Psychiatrist',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile saved successfully'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            backgroundColor: PBMCTheme.successColor,
          ),
        );
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (!_isEditing) return;

    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;

      setState(() => _uploadingPhoto = true);

      final cloudName = kCloudinaryCloudName;
      final preset = kCloudinaryUploadPreset;
      final folder = kCloudinaryFolderRoot;
      final safeId = _safePublicId(
        '${_doctorId ?? "user"}_${DateTime.now().millisecondsSinceEpoch}',
      );
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      http.Response resp;

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        final mime = _mimeFromName(file.name);
        final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';

        resp = await http.post(
          uri,
          body: {
            'upload_preset': preset,
            'file': dataUri,
            'folder': folder,
            'public_id': safeId,
            'filename_override': safeId,
          },
        );
      } else {
        final req = http.MultipartRequest('POST', uri)
          ..fields['upload_preset'] = preset
          ..fields['folder'] = folder
          ..fields['public_id'] = safeId
          ..fields['filename_override'] = safeId
          ..files.add(
            await http.MultipartFile.fromPath(
              'file',
              file.path,
              filename: '$safeId.${_extFromName(file.name)}',
            ),
          );

        final streamed = await req.send();
        resp = await http.Response.fromStream(streamed);
      }

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception('Cloudinary error ${resp.statusCode}: ${resp.body}');
      }

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final secureUrl = (json['secure_url'] ?? '').toString();
      if (secureUrl.isEmpty) throw Exception('Upload ok but no secure_url.');

      setState(() => _photoUrl = secureUrl);

      await FirebaseFirestore.instance
          .collection('psychiatrist')
          .doc(_doctorId)
          .set({
            'photoUrl': secureUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Photo upload failed: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  String _safePublicId(String input) =>
      input.replaceAll(RegExp(r'[^A-Za-z0-9_\-\.]'), '_');

  String _mimeFromName(String filename) {
    switch (_extFromName(filename)) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  String _extFromName(String filename) {
    final parts = filename.split('.');
    return parts.isNotEmpty ? parts.last.toLowerCase() : 'jpg';
  }

  void _addDayAvailability(String day) {
    setState(() {
      _availability.add(DayAvailability(day: day, timeSlots: []));
      _controller.forward(from: 0);
    });
  }

  void _removeDayAvailability(int index) {
    setState(() => _availability.removeAt(index));
  }

  Future<void> _pickTimesAndAddSlot(int dayIndex) async {
    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (ctx, child) => _timePickerTheme(child),
    );
    if (start == null) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (start.hour + 1) % 24, minute: start.minute),
      builder: (ctx, child) => _timePickerTheme(child),
    );
    if (end == null) return;

    setState(
      () => _availability[dayIndex].timeSlots.add(
        TimeSlot(start: start, end: end),
      ),
    );
  }

  void _removeTimeSlot(int dayIndex, int slotIndex) {
    setState(() => _availability[dayIndex].timeSlots.removeAt(slotIndex));
  }

  Widget _timePickerTheme(Widget? child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
      child: Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: const TimePickerThemeData(
            helpTextStyle: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        child: child!,
      ),
    );
  }

  String _format12(TimeOfDay t) {
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final mm = t.minute.toString().padLeft(2, '0');
    final ap = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h12.toString().padLeft(2, '0')}:$mm $ap';
  }

  void _openHelp() => Navigator.pushNamed(context, '/help');
  void _openPrivacy() => Navigator.pushNamed(context, '/privacy');
  void _openAbout() => Navigator.pushNamed(context, '/about');

  Future<void> _logout() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: PBMCTheme.motherDark,
        title: Text('Logout', style: TextStyle(color: PBMCTheme.textPrimary)),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: PBMCTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DSignInScreen()),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.motherDark,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  PBMCTheme.motherPrimary.withOpacity(0.05),
                  PBMCTheme.motherDark.withOpacity(0.3),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: PBMCTheme.motherTextPrimary,
              ),
            )
          else
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  children: [
                    _buildProfileHeader(),

                    // Incomplete Profile Warning
                    if (!_isLoading &&
                        (_fee == 0 ||
                            _photoUrl.isEmpty ||
                            _availability.isEmpty))
                      Container(
                        margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          border: Border.all(color: Colors.orange.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.orange.shade700,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Complete Your Profile',
                                    style: TextStyle(
                                      color: Colors.orange.shade900,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Please add: ${_fee == 0 ? '• Fee ' : ''}${_photoUrl.isEmpty ? '• Photo ' : ''}${_availability.isEmpty ? '• Availability' : ''}',
                                    style: TextStyle(
                                      color: Colors.orange.shade800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionHeader('Basic Information'),
                                const SizedBox(height: 8),
                                _buildReadOnlyField('Name', _name),
                                _buildReadOnlyField('Email', _email),
                                _buildReadOnlyField('Speciality', _speciality),
                                const SizedBox(height: 16),

                                _buildSectionHeader('Professional Details'),
                                const SizedBox(height: 8),
                                _buildReadOnlyField('Experience', _experience),
                                _buildEditableField(
                                  'Education',
                                  _education,
                                  (v) => _education = v ?? '',
                                  hintText: 'MD, PhD, etc.',
                                ),
                                _buildEditableField(
                                  'Consultation Fee (PKR)',
                                  _fee.toStringAsFixed(0),
                                  (v) => _fee = double.tryParse(v ?? '0') ?? 0,
                                  keyboardType: TextInputType.number,
                                  prefixIcon: Icons.payments_outlined,
                                ),
                                const SizedBox(height: 16),

                                _buildSectionHeader('Weekly Availability'),
                                if (_isEditing) ...[
                                  _buildAddDayButton(),
                                  const SizedBox(height: 8),
                                ],
                                if (_availability.isEmpty && !_isEditing)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'No availability set',
                                        style: TextStyle(
                                          color: PBMCTheme.textSecondary,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ),
                                ..._availability.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final day = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: SizeTransition(
                                      sizeFactor: CurvedAnimation(
                                        parent: _controller,
                                        curve: Interval(
                                          0.1 + (0.1 * index),
                                          1.0,
                                          curve: Curves.easeOut,
                                        ),
                                      ),
                                      child: FadeTransition(
                                        opacity: CurvedAnimation(
                                          parent: _controller,
                                          curve: Interval(
                                            0.1 + (0.1 * index),
                                            1.0,
                                            curve: Curves.easeIn,
                                          ),
                                        ),
                                        child: _buildDayAvailabilityCard(
                                          day,
                                          index,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 24),

                                _buildSectionHeader('Account Settings'),
                                const SizedBox(height: 16),
                                _buildSettingsCard(
                                  children: [
                                    _settingsTile(
                                      icon: Icons.help_outline,
                                      title: 'Help & Support',
                                      onTap: _openHelp,
                                    ),
                                    const Divider(height: 1, indent: 52),
                                    _settingsTile(
                                      icon: Icons.privacy_tip_outlined,
                                      title: 'Privacy Policy',
                                      onTap: _openPrivacy,
                                    ),
                                    const Divider(height: 1, indent: 52),
                                    _settingsTile(
                                      icon: Icons.info_outline,
                                      title: 'About App',
                                      onTap: _openAbout,
                                    ),
                                    const Divider(height: 1, indent: 52),
                                    _settingsTile(
                                      icon: Icons.logout,
                                      title: 'Logout',
                                      onTap: _logout,
                                      iconColor: Colors.red[700],
                                      chevron: false,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 40),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (_isSaving) _buildLoadingOverlay(),
          if (_uploadingPhoto)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.25),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: _isLoading
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: FloatingActionButton.extended(
                onPressed: _isEditing
                    ? _saveProfile
                    : () => setState(() => _isEditing = true),
                backgroundColor: PBMCTheme.motherPrimary,
                foregroundColor: Colors.white,
                icon: Icon(_isEditing ? Icons.save : Icons.edit, size: 20),
                label: Text(
                  _isEditing ? 'SAVE' : 'EDIT PROFILE',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PBMCTheme.motherPrimary.withOpacity(0.9),
                PBMCTheme.motherPrimary.withOpacity(0.6),
              ],
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
        ),

        Positioned(
          top: 16,
          left: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),

        Column(
          children: [
            const SizedBox(height: 40),
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.0, 0.3, curve: Curves.easeOutBack),
              ),
              child: GestureDetector(
                onTap: _pickAndUploadPhoto,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: _photoUrl.isNotEmpty
                        ? Image.network(
                            _photoUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, lp) => lp == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  ),
                          )
                        : Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.white.withOpacity(0.8),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            FadeTransition(
              opacity: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.3, 0.5, curve: Curves.easeIn),
              ),
              child: Text(
                _name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      blurRadius: 4,
                      color: Colors.black26,
                      offset: Offset(1, 1),
                    ),
                  ],
                ),
              ),
            ),

            FadeTransition(
              opacity: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.4, 0.6, curve: Curves.easeIn),
              ),
              child: Text(
                _speciality,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.motherPrimary.withOpacity(0.1),
                  PBMCTheme.motherPrimary,
                  PBMCTheme.motherPrimary.withOpacity(0.1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: PBMCTheme.motherDark.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isNotEmpty ? value : 'Not specified',
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    String value,
    void Function(String?) onSaved, {
    String? hintText,
    TextInputType? keyboardType,
    IconData? prefixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          _isEditing
              ? TextFormField(
                  initialValue: value,
                  onSaved: onSaved,
                  keyboardType: keyboardType,
                  style: TextStyle(color: PBMCTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      color: PBMCTheme.textSecondary.withOpacity(0.6),
                    ),
                    filled: true,
                    fillColor: PBMCTheme.motherDark.withOpacity(0.5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    prefixIcon: prefixIcon != null
                        ? Icon(
                            prefixIcon,
                            size: 20,
                            color: PBMCTheme.textSecondary.withOpacity(0.6),
                          )
                        : null,
                  ),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: PBMCTheme.motherDark.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      if (prefixIcon != null) ...[
                        Icon(
                          prefixIcon,
                          size: 20,
                          color: PBMCTheme.textSecondary.withOpacity(0.6),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          value.isNotEmpty ? value : 'Not specified',
                          style: TextStyle(
                            color: PBMCTheme.textPrimary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildAddDayButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _showDaySelectionDialog,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add Availability Day'),
        style: ElevatedButton.styleFrom(
          backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
          foregroundColor: PBMCTheme.motherPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  void _showDaySelectionDialog() {
    final availableDays = _days
        .where((d) => !_availability.any((a) => a.day == d))
        .toList();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: PBMCTheme.motherDark,
        title: Text(
          'Select Day',
          style: TextStyle(color: PBMCTheme.textPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: availableDays.length,
            itemBuilder: (_, i) {
              final day = availableDays[i];
              return ListTile(
                title: Text(
                  day,
                  style: TextStyle(color: PBMCTheme.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _addDayAvailability(day);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDayAvailabilityCard(DayAvailability day, int dayIndex) {
    return Card(
      margin: EdgeInsets.zero,
      color: PBMCTheme.motherDark.withOpacity(0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  day.day,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                if (_isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20),
                    color: Colors.red[700],
                    onPressed: () => _removeDayAvailability(dayIndex),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            if (day.timeSlots.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No time slots added',
                  style: TextStyle(
                    color: PBMCTheme.motherTextPrimary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: day.timeSlots.asMap().entries.map((entry) {
                  final i = entry.key;
                  final slot = entry.value;
                  return Chip(
                    label: Text(
                      '${_format12(slot.start)} – ${_format12(slot.end)}',
                      style: TextStyle(
                        color: PBMCTheme.motherDark,
                        fontSize: 13,
                      ),
                    ),
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(
                        color: PBMCTheme.motherPrimary.withOpacity(0.2),
                      ),
                    ),
                    deleteIcon: _isEditing
                        ? Icon(Icons.close, size: 16, color: Colors.red[700])
                        : null,
                    onDeleted: _isEditing
                        ? () => _removeTimeSlot(dayIndex, i)
                        : null,
                  );
                }).toList(),
              ),

            if (_isEditing) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: const Text('Add Time Slot (Start & End)'),
                  onPressed: () => _pickTimesAndAddSlot(dayIndex),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PBMCTheme.motherPrimary,
                    side: BorderSide(
                      color: PBMCTheme.motherPrimary.withOpacity(0.4),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: children
            .map(
              (child) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: child,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    bool chevron = true,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: (iconColor ?? PBMCTheme.motherPrimary).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 20,
          color: iconColor ?? PBMCTheme.motherPrimary,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(color: PBMCTheme.motherDark, fontSize: 15),
      ),
      trailing: chevron
          ? Icon(
              Icons.chevron_right,
              color: PBMCTheme.textSecondary.withOpacity(0.5),
            )
          : null,
      contentPadding: EdgeInsets.zero,
      minLeadingWidth: 0,
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(PBMCTheme.motherPrimary),
                ),
                const SizedBox(height: 16),
                Text(
                  'Saving Changes...',
                  style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _firstNonEmpty(Map m, List<String> keys) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }
}

class DayAvailability {
  final String day;
  final List<TimeSlot> timeSlots;

  DayAvailability({required this.day, required this.timeSlots});

  factory DayAvailability.fromMap(Map<String, dynamic> map) {
    final slotsRaw = (map['timeSlots'] as List?) ?? const [];
    final slots = <TimeSlot>[];
    for (final x in slotsRaw) {
      if (x is Map<String, dynamic>) {
        slots.add(TimeSlot.fromMap(x));
      } else if (x is String) {
        final tmp = _legacyStringToSlot(x);
        if (tmp != null) slots.add(tmp);
      }
    }
    return DayAvailability(day: map['day'] as String, timeSlots: slots);
  }

  Map<String, dynamic> toMap() => {
    'day': day,
    'timeSlots': timeSlots.map((e) => e.toMap()).toList(),
  };

  static TimeSlot? _legacyStringToSlot(String raw) {
    final s = raw.toLowerCase().replaceAll('–', '-');
    final parts = s.split('-').map((e) => e.trim()).toList();
    if (parts.length != 2) return null;

    TimeOfDay? _parse(String p) {
      final regex = RegExp(r'^(\d{1,2}):(\d{2})\s*([ap]m)?$');
      final m = regex.firstMatch(p);
      if (m == null) return null;
      final h = int.tryParse(m.group(1)!);
      final mm = int.tryParse(m.group(2)!);
      final ap = m.group(3);
      if (h == null || mm == null) return null;
      var hour = h % 12;
      if (ap == 'pm') hour += 12;
      return TimeOfDay(hour: hour, minute: mm);
    }

    final st = _parse(parts[0]);
    final en = _parse(parts[1]);
    if (st == null || en == null) return null;
    return TimeSlot(start: st, end: en);
  }
}

class TimeSlot {
  final TimeOfDay start;
  final TimeOfDay end;

  TimeSlot({required this.start, required this.end});

  Map<String, dynamic> toMap() {
    final s = _toPeriodMap(start);
    final e = _toPeriodMap(end);
    return {
      'start': s,
      'end': e,
      'startMinutes': start.hour * 60 + start.minute,
      'endMinutes': end.hour * 60 + end.minute,
    };
  }

  factory TimeSlot.fromMap(Map<String, dynamic> map) {
    if (map['start'] is Map && map['end'] is Map) {
      final s = _fromPeriodMap(Map<String, dynamic>.from(map['start'] as Map));
      final e = _fromPeriodMap(Map<String, dynamic>.from(map['end'] as Map));
      return TimeSlot(start: s, end: e);
    }
    if (map['startMinutes'] is num && map['endMinutes'] is num) {
      TimeOfDay fm(int mins) => TimeOfDay(hour: mins ~/ 60, minute: mins % 60);
      return TimeSlot(
        start: fm((map['startMinutes'] as num).toInt()),
        end: fm((map['endMinutes'] as num).toInt()),
      );
    }
    if (map['slot'] is String) {
      final s = map['slot'] as String;
      final parts = s.split('-').map((e) => e.trim()).toList();
      if (parts.length == 2) {
        final st = _parseSimple(parts[0]);
        final en = _parseSimple(parts[1]);
        if (st != null && en != null) return TimeSlot(start: st, end: en);
      }
    }
    return TimeSlot(
      start: const TimeOfDay(hour: 9, minute: 0),
      end: const TimeOfDay(hour: 9, minute: 30),
    );
  }

  static Map<String, dynamic> _toPeriodMap(TimeOfDay t) {
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    return {'h': h12, 'm': t.minute, 'period': period};
  }

  static TimeOfDay _fromPeriodMap(Map<String, dynamic> mp) {
    final h12 = (mp['h'] as num?)?.toInt() ?? 12;
    final m = (mp['m'] as num?)?.toInt() ?? 0;
    final ap = (mp['period'] ?? 'AM').toString().toUpperCase();
    int h24 = h12 % 12;
    if (ap == 'PM') h24 += 12;
    return TimeOfDay(hour: h24, minute: m);
  }

  static TimeOfDay? _parseSimple(String raw) {
    final r = RegExp(r'^(\d{1,2}):(\d{2})\s*([AP]M)?$');
    final m = r.firstMatch(raw);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final mm = int.parse(m.group(2)!);
    final ap = (m.group(3) ?? 'AM').toUpperCase();
    int h24 = h % 12;
    if (ap == 'PM') h24 += 12;
    return TimeOfDay(hour: h24, minute: mm);
  }
}
