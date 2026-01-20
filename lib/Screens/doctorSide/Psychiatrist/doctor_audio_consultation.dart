import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';
import '../../../utils/audio_calling.dart';

class DoctorAudioConsultationScreen extends StatefulWidget {
  final String appointmentId;

  const DoctorAudioConsultationScreen({
    super.key,
    required this.appointmentId,
  });

  @override
  State<DoctorAudioConsultationScreen> createState() => _DoctorAudioConsultationScreenState();
}

class _DoctorAudioConsultationScreenState extends State<DoctorAudioConsultationScreen> {
  bool _loading = true;
  String? _roomId;
  String? _motherId;
  String? _motherName;
  String? _slotLabel;
  String? _status;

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
        _motherId = (d['motherId'] ?? '').toString();
        _motherName = (d['motherName'] ?? '').toString();
        _slotLabel = (d['slotLabel'] ?? '').toString();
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

  void _join() {
    if ((_roomId ?? '').isEmpty) {
      _snack('Room is not ready yet. Please try again later.', isErr: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _snack('You must be logged in.', isErr: true);
      return;
    }

    final name = user.displayName ?? 'Mother';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AudioCallingScreen(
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
        title: const Text('Audio Consultation (Doctor)'),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _loading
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
                  Text(_motherName?.isNotEmpty == true ? _motherName! : 'Patient',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Time: ${_slotLabel ?? '-'}'),
                  Text('Status: ${_status ?? '-'}'),
                  const Spacer(),
                  // Call invitation button to call mother directly
                  if (_motherId != null && _motherId!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: ZegoSendCallInvitationButton(
                              isVideoCall: false,
                              invitees: [
                                ZegoUIKitUser(
                                  id: _motherId!,
                                  name: _motherName ?? 'Patient',
                                ),
                              ],
                              buttonSize: const Size(double.infinity, 50),
                              icon: ButtonIcon(
                                icon: const Icon(Icons.call, color: Colors.white),
                                backgroundColor: PBMCTheme.motherPrimary,
                              ),
                              text: 'Call Patient',
                              textStyle: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ZegoSendCallInvitationButton(
                            isVideoCall: true,
                            invitees: [
                              ZegoUIKitUser(
                                id: _motherId!,
                                name: _motherName ?? 'Patient',
                              ),
                            ],
                            iconSize: const Size(50, 50),
                            buttonSize: const Size(50, 50),
                            icon: ButtonIcon(
                              icon: const Icon(Icons.videocam, color: Colors.white),
                              backgroundColor: PBMCTheme.motherPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.call),
                      onPressed: _join,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.motherPrimary,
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
