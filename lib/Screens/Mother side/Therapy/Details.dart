import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

Future<void> showDoctorDetailsSheet(
    BuildContext context, {
      required String doctorId,
    }) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.5),
    builder: (_) => DoctorDetailsSheet(doctorId: doctorId),
  );
}

class DoctorDetailsSheet extends StatelessWidget {
  final String doctorId;
  const DoctorDetailsSheet({super.key, required this.doctorId});

  Stream<DocumentSnapshot<Map<String, dynamic>>> _doc$() =>
      FirebaseFirestore.instance.collection('Doctors').doc(doctorId).snapshots();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _doc$(),
                  builder: (_, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      );
                    }
                    if (!snap.hasData || !snap.data!.exists) {
                      return const Center(
                        child: Text('Doctor not found', style: TextStyle(color: Colors.white)),
                      );
                    }

                    final x = snap.data!.data()!;
                    final name = (x['displayName'] ?? x['name'] ?? 'Doctor').toString();
                    final about = (x['about'] ?? '').toString();
                    final photo = (x['photoUrl'] ?? '').toString();
                    final feeNum = (x['fee'] is num) ? x['fee'] as num : num.tryParse('${x['fee']}') ?? 0;
                    final fee = feeNum.toDouble();
                    final specialties = (x['specialties'] is List)
                        ? List<String>.from(x['specialties'])
                        : <String>[];

                    return ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                              child: photo.isEmpty
                                  ? const Icon(Icons.person, size: 36, color: Colors.white70)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Fee: PKR ${fee.toStringAsFixed(0)}',
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _card(
                          context,
                          title: 'About',
                          child: Text(
                            about.isEmpty ? '—' : about,
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ),
                        const SizedBox(height: 8),

                        _card(
                          context,
                          title: 'Specialties',
                          child: Text(
                            specialties.isEmpty ? '—' : specialties.join(', '),
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ),
                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PBMCTheme.primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              // Navigator.pushNamed(
                              //   context,
                              //   '/mother-request',
                              //   arguments: {
                              //     'doctorId': doctorId,
                              //     'doctorName': name,
                              //     'fee': fee,
                              //   },
                              // );
                            },
                            child: const Text('Request Therapy'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, {required String title, required Widget child}) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Colors.black87,
                )),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }
}
