import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/RequestStatus.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/core/local_notify.dart';

class TherapyRequestScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final String doctorImage;
  final double fee;
  final String slotLabel;
  final String? existingRequestId;

  const TherapyRequestScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.doctorImage,
    required this.fee,
    required this.slotLabel,
    this.existingRequestId,
  });

  @override
  State<TherapyRequestScreen> createState() => _TherapyRequestScreenState();
}

class _TherapyRequestScreenState extends State<TherapyRequestScreen>
    with TickerProviderStateMixin {
  final _message = TextEditingController();
  bool _attachPrescription = false;
  final _prescNotes = TextEditingController();
  String _method = 'video';

  Uint8List? _pickedBytes;
  String? _pickedName;
  String? _uploadedUrl;
  bool _uploading = false;
  bool _submitting = false;
  bool _isWaiting = false;
  String? _requestId;
  StreamSubscription<DocumentSnapshot>? _requestSubscription;

  late AnimationController _fadeController;
  late AnimationController _cardScaleController;
  late AnimationController _submitButtonController;
  late AnimationController _waitingController;
  late AnimationController _pulseController;
  late AnimationController _breathingController;

  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<double> _cardScaleAnimation;
  late Animation<double> _submitButtonAnimation;
  late Animation<Color?> _submitButtonColorAnimation;
  late Animation<double> _waitingAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _breathingAnimation;

  @override
  void initState() {
    super.initState();
    _method = 'video';
    if (widget.existingRequestId != null) {
      _requestId = widget.existingRequestId;
      _isWaiting = true;
      _setupRequestListener();
    }

    _initAnimations();
  }

  void _selectMethod(String method) {
    setState(() {
      _method = method;
    });
  }

  void _initAnimations() {
    // Main fade animation
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOutCirc,
    );

    // Card scale animation
    _cardScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _cardScaleAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.05), weight: 1),
          TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 1),
        ]).animate(
          CurvedAnimation(
            parent: _cardScaleController,
            curve: Curves.elasticOut,
          ),
        );

    // Submit button animation
    _submitButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _submitButtonAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _submitButtonController, curve: Curves.easeInOut),
    );
    _submitButtonColorAnimation = ColorTween(
      begin: PBMCTheme.primaryColor.withOpacity(0.5),
      end: PBMCTheme.primaryColor,
    ).animate(_submitButtonController);

    // Waiting animation
    _waitingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _waitingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _waitingController, curve: Curves.easeInOut),
    );

    // Pulse animation for waiting screen
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Breathing animation for form elements
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);
    _breathingAnimation = Tween<double>(begin: 0.998, end: 1.002).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOut),
    );

    // Start animations
    _fadeController.forward();
    _cardScaleController.forward();
    _submitButtonController.repeat(reverse: true);

    if (_isWaiting) {
      _waitingController.repeat(reverse: true);
    }
  }

  void _setupRequestListener() {
    if (_requestId == null) return;

    _requestSubscription = FirebaseFirestore.instance
        .collection('therapy_requests')
        .doc(_requestId)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            final status = snapshot.data()?['status'] as String?;
            if (status != 'pending') {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (_, __, ___) =>
                        RequestStatusScreen(requestId: _requestId!),
                    transitionsBuilder: (_, animation, __, child) {
                      return FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.9, end: 1.0).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutQuart,
                            ),
                          ),
                          child: child,
                        ),
                      );
                    },
                    transitionDuration: const Duration(milliseconds: 800),
                  ),
                );
              });
            }
          }
        });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _cardScaleController.dispose();
    _submitButtonController.dispose();
    _waitingController.dispose();
    _pulseController.dispose();
    _breathingController.dispose();
    _requestSubscription?.cancel();
    _message.dispose();
    _prescNotes.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
    );
    if (res != null && res.files.isNotEmpty) {
      setState(() {
        _pickedBytes = res.files.first.bytes;
        _pickedName = res.files.first.name;
        _uploadedUrl = null;
      });
    }
  }

  Future<void> _uploadToCloudinary() async {
    if (_pickedBytes == null) return;
    setState(() => _uploading = true);
    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/ddanhevqe/auto/upload',
      );
      final req = http.MultipartRequest('POST', uri);
      req.fields['upload_preset'] = 'pbmc_unsigned';
      req.fields['folder'] = 'therapy/prescriptions';
      req.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _pickedBytes!,
          filename: _pickedName ?? 'file.bin',
          contentType: MediaType.parse(
            lookupMimeType(_pickedName ?? 'file.bin') ??
                'application/octet-stream',
          ),
        ),
      );
      final resp = await http.Response.fromStream(await req.send());
      if (resp.statusCode == 200) {
        final url = RegExp(
          r'"secure_url":"([^"]+)"',
        ).firstMatch(resp.body)?.group(1)?.replaceAll(r'\/', '/');
        setState(() => _uploadedUrl = url);
      } else {
        _showErrorSnackbar('Upload failed: ${resp.statusCode}');
      }
    } catch (e) {
      _showErrorSnackbar('Upload error: $e');
    } finally {
      setState(() => _uploading = false);
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ---------- Slot parsing helpers ----------
  static const _weekdayToInt = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  (DateTime, DateTime) _parseSlotLabelLocal(String label) {
    final parts = label.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) {
      final now = DateTime.now();
      return (now, now.add(const Duration(minutes: 30)));
    }
    final dayStr = parts.first.toLowerCase();
    final weekday = _weekdayToInt[dayStr];
    final timeRange = label.substring(parts.first.length).trim();
    final splitter = RegExp(r'(–|-|to)');
    final range = timeRange
        .split(splitter)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    String startStr, endStr;
    if (range.length >= 2) {
      startStr = range[0];
      endStr = range[1];
    } else {
      startStr = timeRange;
      endStr = _addMinutesToTimeString(timeRange, 30);
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysAhead = ((weekday ?? now.weekday) - now.weekday) % 7;
    var base = today.add(Duration(days: daysAhead));
    DateTime _combine(DateTime d, String timeStr) {
      final t = DateFormat('h:mm a').parse(timeStr);
      return DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }

    var start = _combine(base, startStr);
    var end = _combine(base, endStr);
    if (daysAhead == 0 && start.isBefore(now)) {
      start = start.add(const Duration(days: 7));
      end = end.add(const Duration(days: 7));
    }
    return (start, end);
  }

  static String _addMinutesToTimeString(String time, int minutes) {
    final dt = DateFormat('h:mm a').parse(time);
    return DateFormat('h:mm a').format(dt.add(Duration(minutes: minutes)));
  }

  Future<void> _notifyDoctorOnRequest() async {
    setState(() {
      _uploading = true;
    });
    try {
      // 1. Create Firestore notification for doctor
      await FirebaseFirestore.instance.collection('notifications').add({
        'toUser': widget.doctorId,
        'title': 'New Therapy Request',
        'body': 'You have received a new therapy request from a mother.',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      print('Firestore notification created successfully');

      // 2. Fetch doctor's token from Firestore (for local debug/logging)
      final doctorDoc = await FirebaseFirestore.instance
          .collection('Doctors')
          .doc(widget.doctorId)
          .get();
      final fcmToken = doctorDoc.data()?['fcmToken'] as String?;

      if (fcmToken != null && fcmToken.isNotEmpty) {
        print('Doctor FCM token found: $fcmToken');

        // 3. Call Firebase Function endpoint to send push
        final url = Uri.parse(
          'https://asia-south1-pbmc-fd391.cloudfunctions.net/sendFcmMessage',
        );

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'token': fcmToken,
            'title': 'New Therapy Request',
            'body': 'You have a new therapy request from a mother.',
            'data': {
              'type': 'therapy_request',
              'doctorId': widget.doctorId,
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            },
          }),
        );

        if (response.statusCode == 200) {
          print('Push notification sent successfully via Cloud Function');
        } else {
          print('Push notification failed: ${response.statusCode}');
          print('Response: ${response.body}');
        }
      } else {
        print('⚠️ WARNING: Doctor FCM token is missing or empty');
      }
    } catch (e, st) {
      print('ERROR in _notifyDoctorOnRequest: $e');
      print('Stack trace: $st');
    } finally {
      setState(() {
        _uploading = false;
      });
    }
  }

  // Send local notification to mother for confirmation
  Future<void> _notifyMotherConfirmation() async {
    try {
      // Initialize local notifications
      await LocalNotify.init();

      // Show confirmation notification to mother
      await LocalNotify.showInstant(
        title: 'Request Sent Successfully',
        body: 'Your therapy request has been sent to Dr. ${widget.doctorName}',
      );

      print('Local confirmation notification shown to mother');
    } catch (e) {
      print('ERROR showing local notification to mother: $e');
    }
  }

  Future<void> _submit() async {
    if (_submitting || _isWaiting) return;
    setState(() {
      _submitting = true;
      _submitButtonController.stop();
    });
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _showErrorSnackbar('You must be logged in');
        return;
      }
      // Check if slot is already booked
      final slotLabel = widget.slotLabel;
      final doctorId = widget.doctorId;
      final slotQuery = await FirebaseFirestore.instance
          .collection('therapy_requests')
          .where('doctorId', isEqualTo: doctorId)
          .where('slotLabel', isEqualTo: slotLabel)
          .where('status', isNotEqualTo: 'cancelled')
          .get();
      if (slotQuery.docs.isNotEmpty) {
        _showErrorSnackbar(
          'This slot is already booked. Please choose another time.',
        );
        setState(() => _submitting = false);
        return;
      }
      final ref = FirebaseFirestore.instance
          .collection('therapy_requests')
          .doc();
      await ref.set({
        'id': ref.id,
        'doctorId': widget.doctorId,
        'doctorName': widget.doctorName,
        'doctorImage': widget.doctorImage,
        'fee': widget.fee,
        'slotLabel': widget.slotLabel,
        'motherId': uid,
        'status': 'pending',
        'method': _method,
        'message': _message.text.trim(),
        'prescriptionUrl': _uploadedUrl,
        'prescriptionNotes': _prescNotes.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Show notification: Therapy request submitted
      print('Attempting to notify doctor on request...');
      await _notifyDoctorOnRequest();
      print('Notification process completed.');
      // Show local notification: Therapy request submitted
      await LocalNotify.showInstant(
        title: 'Therapy Request Sent',
        body: 'Your therapy request has been sent to the doctor.',
      );
      // Show confirmation dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Request Sent'),
          content: const Text(
            'Your therapy request has been sent to the doctor.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      _setupRequestListener();
    } catch (e) {
      _showErrorSnackbar('Submission failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Therapy Request',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: PBMCTheme.buildBackground(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedBuilder(
                      animation: _cardScaleAnimation,
                      builder: (context, child) {
                        final safeScale = _cardScaleAnimation.value.clamp(
                          0.0,
                          1.0,
                        );
                        return Transform.scale(scale: safeScale, child: child);
                      },
                      child: _buildDoctorInfoCard(),
                    ),
                    const SizedBox(height: 24),
                    _buildMethodSelection(),
                    const SizedBox(height: 24),
                    _buildProblemDescription(),
                    const SizedBox(height: 24),
                    _buildPrescriptionAttachment(),
                    const SizedBox(height: 24),
                    _buildSubmitButton(),
                  ],
                ),
              ),

              // if (_isWaiting) _buildWaitingOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoctorInfoCard() {
    return Card(
      color: PBMCTheme.cardColor,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: PBMCTheme.primaryColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Hero(
              tag: 'doctor-avatar-${widget.doctorId}',
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      PBMCTheme.primaryColor.withOpacity(0.8),
                      PBMCTheme.primaryColor,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: widget.doctorImage.isNotEmpty
                      ? Image.network(
                          widget.doctorImage,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person,
                            size: 40,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.person, size: 40, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.doctorName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Selected: ${widget.slotLabel}',
                    style: const TextStyle(fontSize: 15, color: Colors.white70),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.monetization_on,
                        size: 18,
                        color: PBMCTheme.primaryColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Rs ${widget.fee.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodSelection() {
    return ScaleTransition(
      scale: _breathingAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Session Method',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildMethodChip('Video', Icons.videocam, 'video'),
              _buildMethodChip('Audio', Icons.mic, 'audio'),
              _buildMethodChip('In-person', Icons.person_pin, 'in_person'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMethodChip(String label, IconData icon, String value) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: ChoiceChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: _method == value ? Colors.white : PBMCTheme.primaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: _method == value ? Colors.white : Colors.white70,
              ),
            ),
          ],
        ),
        selected: _method == value,
        onSelected: (selected) {
          setState(() => _method = value);
        },
        selectedColor: PBMCTheme.primaryColor,
        backgroundColor: Colors.white.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: PBMCTheme.primaryColor.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildProblemDescription() {
    return ScaleTransition(
      scale: _breathingAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Describe Your Concern',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: PBMCTheme.primaryColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: TextField(
              controller: _message,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText:
                    'Please describe your problem or any notes for the doctor...',
                hintStyle: const TextStyle(color: Colors.white54),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionAttachment() {
    return ScaleTransition(
      scale: _breathingAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: SwitchListTile(
              key: ValueKey(_attachPrescription),
              title: const Text(
                'Attach Prescription',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              subtitle: const Text(
                'Optional - attach any relevant medical documents',
                style: TextStyle(color: Colors.white70),
              ),
              value: _attachPrescription,
              onChanged: (value) {
                setState(() => _attachPrescription = value);
              },
              activeColor: PBMCTheme.primaryColor,
              inactiveTrackColor: Colors.white.withOpacity(0.2),
              contentPadding: EdgeInsets.zero,
            ),
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _attachPrescription
                ? _buildFileUploadSection()
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildFileUploadSection() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: PBMCTheme.primaryColor.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: OutlinedButton(
            onPressed: _pickFile,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              side: BorderSide(color: PBMCTheme.primaryColor, width: 1.5),
              backgroundColor: Colors.transparent,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.attach_file, color: PBMCTheme.primaryColor),
                const SizedBox(width: 10),
                const Text(
                  'Select File',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_pickedName != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: PBMCTheme.primaryColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file, color: PBMCTheme.primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _pickedName!,
                    style: const TextStyle(fontSize: 16, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_uploadedUrl == null && !_uploading)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => setState(() {
                      _pickedBytes = null;
                      _pickedName = null;
                    }),
                  ),
              ],
            ),
          ),
        ],

        if (_pickedBytes != null && !_uploading && _uploadedUrl == null) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _uploadToCloudinary,
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 4,
              ),
              child: const Text(
                'Upload File',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],

        if (_uploading) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(PBMCTheme.primaryColor),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Uploading...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],

        if (_uploadedUrl != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.green.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[300]),
                const SizedBox(width: 12),
                const Text(
                  'File uploaded successfully',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: PBMCTheme.primaryColor.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: TextField(
            controller: _prescNotes,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Notes about prescription (optional)',
              labelStyle: const TextStyle(color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
            maxLines: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return AnimatedBuilder(
      animation: _submitButtonController,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + (_submitButtonAnimation.value * 0.05),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: PBMCTheme.primaryColor.withOpacity(
                    0.3 * _submitButtonAnimation.value,
                  ),
                  blurRadius: 15,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _submitButtonColorAnimation.value,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 0,
                ),
                child: _submitting
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: const AlwaysStoppedAnimation(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'SEND REQUEST',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
