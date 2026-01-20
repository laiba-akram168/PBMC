import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';
import '../../../utils/video_calling.dart';

class DoctorVideoConsultationScreen extends StatefulWidget {
  final String appointmentId;

  const DoctorVideoConsultationScreen({
    super.key,
    required this.appointmentId,
  });

  @override
  State<DoctorVideoConsultationScreen> createState() => _DoctorVideoConsultationScreenState();
}

class _DoctorVideoConsultationScreenState extends State<DoctorVideoConsultationScreen> {
  bool _loading = true;
  String? _roomId;
  String? _motherId;
  String? _motherName;
  String? _slotLabel;
  String? _status;
  String? _motherProfileImage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _snack('You must be logged in.', isErr: true);
        Navigator.pop(context);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.appointmentId)
          .get();

      if (!doc.exists) {
        _snack('Appointment not found.', isErr: true);
        Navigator.pop(context);
        return;
      }

      final d = doc.data()!;
      if (d['doctorId'] != uid) {
        _snack('You are not the assigned doctor for this session.', isErr: true);
        Navigator.pop(context);
        return;
      }

      setState(() {
        _roomId = (d['roomId'] ?? '').toString();
        _motherName = (d['motherName'] ?? '').toString();
        _slotLabel = (d['slotLabel'] ?? '').toString();
        _status = (d['status'] ?? '').toString();
        _motherProfileImage = (d['motherProfileImage'] ?? '').toString();
        _loading = false;
      });
    } catch (e) {
      _snack('Failed to load: $e', isErr: true);
      setState(() => _loading = false);
    }
  }

  void _snack(String msg, {bool isErr = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isErr ? Colors.red[700] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // Request camera and microphone permissions on mobile platforms
  Future<bool> _ensureAVPermissions() async {
    // On web, permissions are handled by the browser prompt via Zego
    if (kIsWeb) return true;

    final cam = await Permission.camera.status;
    final mic = await Permission.microphone.status;

    // If both already granted
    if (cam.isGranted && mic.isGranted) return true;

    // Request the needed ones
    final statuses = await [Permission.camera, Permission.microphone].request();
    final camGranted = statuses[Permission.camera]?.isGranted ?? false;
    final micGranted = statuses[Permission.microphone]?.isGranted ?? false;

    if (camGranted && micGranted) return true;

    // If permanently denied, prompt to settings
    final camPermanentlyDenied = (await Permission.camera.isPermanentlyDenied);
    final micPermanentlyDenied = (await Permission.microphone.isPermanentlyDenied);

    if (camPermanentlyDenied || micPermanentlyDenied) {
      _snack('Camera/Microphone permissions are permanently denied. Please enable them in Settings.', isErr: true);
      await openAppSettings();
      return false;
    }

    _snack('Camera/Microphone permissions are required to start the call.', isErr: true);
    return false;
  }

  void _join() async {
    if ((_roomId ?? '').isEmpty) {
      _snack('Room is not ready yet. Please try again later.', isErr: true);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _snack('You must be logged in.', isErr: true);
      return;
    }

    // Ensure permissions on mobile before joining
    final ok = await _ensureAVPermissions();
    if (!ok) return;

    final name = user.displayName ?? 'Doctor';
    if (kIsWeb) {
      // On web, Zego will prompt for camera/mic permissions automatically.
      // If the browser blocks camera, show a helpful message.
      try {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoCallingScreen(
              roomId: _roomId!,
              userId: user.uid,
              userName: name,
            ),
          ),
        );
      } catch (e) {
        _snack('Camera access failed on web. Please allow camera permission in your browser and use HTTPS.', isErr: true);
      }
    } else {
      // On mobile, join as usual
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoCallingScreen(
            roomId: _roomId!,
            userId: user.uid,
            userName: name,
          ),
        ),
      );
    }
  }

  Widget _buildStatusBadge(String status) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    switch (status.toLowerCase()) {
      case 'scheduled':
        backgroundColor = Colors.blue[50]!;
        textColor = Colors.blue[800]!;
        displayText = 'Scheduled';
        break;
      case 'in progress':
        backgroundColor = Colors.orange[50]!;
        textColor = Colors.orange[800]!;
        displayText = 'In Progress';
        break;
      case 'completed':
        backgroundColor = Colors.green[50]!;
        textColor = Colors.green[800]!;
        displayText = 'Completed';
        break;
      case 'cancelled':
        backgroundColor = Colors.red[50]!;
        textColor = Colors.red[800]!;
        displayText = 'Cancelled';
        break;
      default:
        backgroundColor = Colors.grey[50]!;
        textColor = Colors.grey[800]!;
        displayText = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        displayText,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Consultation'),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: PBMCTheme.motherPrimary),
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _loading
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(PBMCTheme.motherPrimary),
              ),
              SizedBox(height: 16),
              Text(
                'Loading appointment details...',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
                        backgroundImage: _motherProfileImage?.isNotEmpty == true
                            ? NetworkImage(_motherProfileImage!) as ImageProvider
                            : const AssetImage('assets/images/default_profile.png'),
                        child: _motherProfileImage?.isEmpty == true
                            ? Icon(
                          Icons.person,
                          size: 40,
                          color: PBMCTheme.motherPrimary,
                        )
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _motherName?.isNotEmpty == true ? _motherName! : 'Patient',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Video Consultation',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildStatusBadge(_status ?? 'Unknown'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Details Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            color: PBMCTheme.motherPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Appointment Time',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: Text(
                          _slotLabel ?? 'Not specified',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.grey[700],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Icon(
                            Icons.video_call,
                            color: PBMCTheme.motherPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Room Status',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 32),
                        child: Text(
                          _roomId?.isNotEmpty == true
                              ? 'Ready to join'
                              : 'Room not available',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: _roomId?.isNotEmpty == true
                                ? Colors.green[700]
                                : Colors.orange[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Join Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _join,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.motherPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 2,
                    shadowColor: PBMCTheme.motherPrimary.withOpacity(0.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.videocam, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        'Join Video Consultation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Help Text
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Ensure you have a stable internet connection and are in a quiet, well-lit environment.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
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