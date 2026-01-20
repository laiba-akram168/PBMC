import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/Screens/Mother side/Therapy/upcomingSession.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';

import '../../../utils/video_calling.dart';

class MotherVideoConsultationScreen extends StatefulWidget {
  final String appointmentId;

  const MotherVideoConsultationScreen({
    super.key,
    required this.appointmentId,
  });

  @override
  State<MotherVideoConsultationScreen> createState() => _MotherVideoConsultationScreenState();
}

class _MotherVideoConsultationScreenState extends State<MotherVideoConsultationScreen> {
  bool _loading = true;
  String? _roomId;
  String? _doctorId;
  String? _doctorName;
  String? _slotLabel;
  String? _method;
  String? _status;
  String? _doctorImage;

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
      if (d['motherId'] != uid) {
        _snack('This appointment is not yours.', isErr: true);
        Navigator.pop(context);
        return;
      }

      setState(() {
        _roomId = (d['roomId'] ?? '').toString();
        _doctorId = (d['doctorId'] ?? '').toString();
        _doctorName = (d['doctorName'] ?? '').toString();
        _doctorImage = (d['doctorImage'] ?? '').toString();
        _slotLabel = (d['slotLabel'] ?? '').toString();
        _method = (d['method'] ?? '').toString();
        _status = (d['status'] ?? '').toString();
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

  Future<void> _openVideoCallWithPermission() async {
    if ((_roomId ?? '').isEmpty) {
      _snack('Room is not ready yet. Please try again later.', isErr: true);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _snack('You must be logged in.', isErr: true);
      return;
    }
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      _snack('Camera permission is required to join the video call.', isErr: true);
      return;
    }
    final name = user.displayName ?? 'Mother';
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


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Consultation'),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.event_available),
            onPressed: () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const UpcomingSessionScreen()));
            },
          )
        ],
      ),
      body: PBMCTheme.buildBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundImage:
                        (_doctorImage != null && _doctorImage!.isNotEmpty)
                            ? NetworkImage(_doctorImage!)
                            : null,
                        child: (_doctorImage == null || _doctorImage!.isEmpty)
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_doctorName ?? 'Doctor',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('Time: ${_slotLabel ?? '-'}'),
                            Text('Status: ${_status ?? '-'}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.videocam),
                    title: const Text('Session Type'),
                    subtitle: Text((_method ?? 'Video')),
                  ),
                  const Spacer(),
                  // Call invitation button to call doctor directly
                  if (_doctorId != null && _doctorId!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: ZegoSendCallInvitationButton(
                              isVideoCall: true,
                              invitees: [
                                ZegoUIKitUser(
                                  id: _doctorId!,
                                  name: _doctorName ?? 'Doctor',
                                ),
                              ],
                              buttonSize: const Size(double.infinity, 50),
                              icon: ButtonIcon(
                                icon: const Icon(Icons.videocam, color: Colors.white),
                                backgroundColor: PBMCTheme.primaryColor,
                              ),
                              text: 'Video Call Doctor',
                              textStyle: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ZegoSendCallInvitationButton(
                            isVideoCall: false,
                            invitees: [
                              ZegoUIKitUser(
                                id: _doctorId!,
                                name: _doctorName ?? 'Doctor',
                              ),
                            ],
                            iconSize: const Size(50, 50),
                            buttonSize: const Size(50, 50),
                            icon: ButtonIcon(
                              icon: const Icon(Icons.call, color: Colors.white),
                              backgroundColor: PBMCTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      onPressed: _openVideoCallWithPermission,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      label: const Text('Join Room'),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
