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

  Future<Map<String, dynamic>> _fetchDoctorData() async {
    final result = <String, dynamic>{};

    // Try doctor-profiles first (has most detailed info)
    final profileSnap = await FirebaseFirestore.instance
        .collection('doctor-profiles')
        .doc(doctorId)
        .get();

    if (profileSnap.exists) {
      result.addAll(profileSnap.data() ?? {});
    }

    // Get basic info from Doctors collection
    final doctorSnap = await FirebaseFirestore.instance
        .collection('Doctors')
        .doc(doctorId)
        .get();

    if (doctorSnap.exists) {
      final doctorData = doctorSnap.data() ?? {};
      // Merge, but don't override existing values from doctor-profiles
      doctorData.forEach((key, value) {
        if (!result.containsKey(key) ||
            result[key] == null ||
            result[key] == '') {
          result[key] = value;
        }
      });
    }

    // Try psychiatrist collections for additional data
    final psychCollections = ['psychiatrist', 'Psychiatrist'];
    for (final collName in psychCollections) {
      final psychSnap = await FirebaseFirestore.instance
          .collection(collName)
          .doc(doctorId)
          .get();

      if (psychSnap.exists) {
        final psychData = psychSnap.data() ?? {};
        psychData.forEach((key, value) {
          if (!result.containsKey(key) ||
              result[key] == null ||
              result[key] == '') {
            result[key] = value;
          }
        });
        break;
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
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
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _fetchDoctorData(),
                  builder: (_, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      );
                    }
                    if (!snap.hasData || snap.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          'Doctor not found',
                          style: TextStyle(color: Colors.white),
                        ),
                      );
                    }

                    final x = snap.data!;

                    // Handle name from multiple possible fields
                    final name = (x['name'] ?? x['displayName'] ?? 'Doctor')
                        .toString();

                    // Handle bio/about from multiple fields
                    final about =
                        (x['bio'] ?? x['about'] ?? x['description'] ?? '')
                            .toString();

                    // Handle photo from multiple fields
                    final photo =
                        (x['imageUrl'] ??
                                x['photoUrl'] ??
                                x['profileImage'] ??
                                '')
                            .toString();

                    // Handle fee safely
                    final feeNum = (x['fee'] is num)
                        ? x['fee'] as num
                        : num.tryParse('${x['fee'] ?? 0}') ?? 0;
                    final fee = feeNum.toDouble();

                    // Handle specialization/specialty
                    final specialization =
                        (x['specialization'] ??
                                x['specialty'] ??
                                x['speciality'] ??
                                '')
                            .toString();

                    // Handle education
                    final education = (x['education'] ?? '').toString();

                    // Handle experience
                    final experience = (x['experience'] ?? '').toString();

                    // Handle certifications
                    final certifications = (x['certifications'] ?? '')
                        .toString();

                    return ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundImage: photo.isNotEmpty
                                  ? NetworkImage(photo)
                                  : null,
                              child: photo.isEmpty
                                  ? const Icon(
                                      Icons.person,
                                      size: 36,
                                      color: Colors.white70,
                                    )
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
                                  if (specialization.isNotEmpty)
                                    Text(
                                      specialization,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Fee: PKR ${fee.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (about.isNotEmpty)
                          _card(
                            context,
                            title: 'About',
                            child: Text(
                              about,
                              style: const TextStyle(color: Colors.black87),
                            ),
                          ),
                        if (about.isNotEmpty) const SizedBox(height: 8),

                        if (education.isNotEmpty)
                          _card(
                            context,
                            title: 'Education',
                            child: Text(
                              education,
                              style: const TextStyle(color: Colors.black87),
                            ),
                          ),
                        if (education.isNotEmpty) const SizedBox(height: 8),

                        if (experience.isNotEmpty)
                          _card(
                            context,
                            title: 'Experience',
                            child: Text(
                              experience,
                              style: const TextStyle(color: Colors.black87),
                            ),
                          ),
                        if (experience.isNotEmpty) const SizedBox(height: 8),

                        if (certifications.isNotEmpty)
                          _card(
                            context,
                            title: 'Certifications',
                            child: Text(
                              certifications,
                              style: const TextStyle(color: Colors.black87),
                            ),
                          ),
                        if (certifications.isNotEmpty)
                          const SizedBox(height: 8),

                        if (about.isEmpty &&
                            education.isEmpty &&
                            experience.isEmpty &&
                            certifications.isEmpty)
                          _card(
                            context,
                            title: 'Profile Information',
                            child: const Text(
                              'No additional information available',
                              style: TextStyle(
                                color: Colors.black54,
                                fontStyle: FontStyle.italic,
                              ),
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
                            },
                            child: const Text('Close'),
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

  Widget _card(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }
}
