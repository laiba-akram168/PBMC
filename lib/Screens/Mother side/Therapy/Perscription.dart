import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class PerscriptionScreen extends StatefulWidget {
  final String appointmentId;
  const PerscriptionScreen({super.key, required this.appointmentId});

  @override
  State<PerscriptionScreen> createState() => _PerscriptionScreenState();
}

class _PerscriptionScreenState extends State<PerscriptionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getAppt() {
    return FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.appointmentId)
        .get();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _getLatestPrescription() {
    return FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.appointmentId)
        .collection('prescriptions')
        .orderBy('createdAt', descending: true)
        .get();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prescription & Notes', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: FadeTransition(
        opacity: _fade,
        child: PBMCTheme.buildBackground(
          child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: _getAppt(),
            builder: (context, apptSnap) {
              if (apptSnap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(Colors.white)),
                );
              }
              if (!apptSnap.hasData || !apptSnap.data!.exists) {
                return const Center(
                  child: Text('Appointment not found', style: TextStyle(color: Colors.white)),
                );
              }

              // Appointment exists — now get the latest prescription under it
              return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                future: _getLatestPrescription(),
                builder: (context, rxSnap) {
                  if (rxSnap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(Colors.white)),
                    );
                  }

                  final docs = rxSnap.data?.docs ?? const [];
                  final hasRx = docs.isNotEmpty;
                  final rx = hasRx ? docs.first.data() : <String, dynamic>{};

                  final notes = (rx['notes'] ?? '').toString().trim();
                  final url = (rx['downloadUrl'] ?? '').toString().trim();
                  final fileName = (rx['fileName'] ?? '').toString().trim();
                  final contentType = (rx['contentType'] ?? '').toString().trim();

                  return SlideTransition(
                    position: _slide,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _section(
                            icon: Icons.note_alt,
                            title: 'DOCTOR NOTES',
                            child: Text(
                              hasRx && notes.isNotEmpty ? notes : 'No notes yet',
                              style: const TextStyle(fontSize: 16, color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _section(
                            icon: Icons.medication,
                            title: 'PRESCRIPTION',
                            child: hasRx && url.isNotEmpty
                                ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (fileName.isNotEmpty || contentType.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: Text(
                                      '${fileName.isNotEmpty ? fileName : 'File'}'
                                          '${contentType.isNotEmpty ? ' • $contentType' : ''}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                                  ),
                                  child: SelectableText(url, style: const TextStyle(color: Colors.white)),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final uri = Uri.parse(url);
                                      final ok = await canLaunchUrl(uri);
                                      if (!ok) {
                                        _toast('Could not open URL');
                                        return;
                                      }
                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                    },
                                    icon: const Icon(Icons.open_in_new),
                                    label: const Text('Open Prescription'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: PBMCTheme.primaryColor,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                  ),
                                ),
                              ],
                            )
                                : const Text(
                              'No prescription uploaded yet.',
                              style: TextStyle(fontSize: 16, color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 20, color: PBMCTheme.primaryColor),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                )),
          ]),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
