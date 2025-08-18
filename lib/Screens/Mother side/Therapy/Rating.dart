import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class RatingScreen extends StatefulWidget {
  final String appointmentId;
  final String doctorName; // kept for compatibility; will be overridden by fetched data when possible
  const RatingScreen({super.key, required this.appointmentId, required this.doctorName});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  double _rating = 4.0;
  final _feedback = TextEditingController();
  bool _saving = false;

  String? _doctorId;
  String? _doctorName;
  String? _doctorImage;
  String? _doctorSpecialization;
  String? _doctorHospital;

  bool _loading = true;
  bool _alreadyRated = false;

  @override
  void initState() {
    super.initState();
    _loadAppointmentAndDoctor();
  }

  Future<void> _loadAppointmentAndDoctor() async {
    final db = FirebaseFirestore.instance;
    final id = widget.appointmentId.trim();

    if (id.isEmpty) {
      _toast('No appointment id provided.');
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      debugPrint('[RatingScreen] loading appointment $id');

      // 1) Get appointment with a timeout (e.g., 10s)
      final apptSnap = await db
          .collection('appointments')
          .doc(id)
          .get()
          .timeout(const Duration(seconds: 10));

      if (!apptSnap.exists) {
        _toast('Appointment not found.');
        return; // finally{} will clear loader
      }

      final appt = apptSnap.data() as Map<String, dynamic>;
      final doctorId = (appt['doctorId'] ?? '').toString();
      final doctorName = (appt['doctorName'] ?? widget.doctorName).toString();
      final doctorImage = (appt['doctorImage'] ?? '').toString();

      // 2) Already rated?
      final prior = await db
          .collection('ratings')
          .where('appointmentId', isEqualTo: id)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 10));

      bool already = prior.docs.isNotEmpty || (appt['rated'] == true);

      // 3) Fetch doctor profile (optional)
      String? specialization;
      String? hospital;
      String? profileImg;

      if (doctorId.isNotEmpty) {
        DocumentSnapshot<Map<String, dynamic>>? docSnap;
        try {
          final try1 = await db.collection('Doctors').doc(doctorId).get();
          docSnap = try1.exists ? try1 : await db.collection('doctors').doc(doctorId).get();
        } catch (_) {}

        if (docSnap?.exists == true) {
          final m = docSnap!.data()!;
          specialization = (m['specialization'] ?? m['category'] ?? m['specialty'] ?? '').toString();
          hospital = (m['hospital'] ?? m['clinic'] ?? '').toString();
          profileImg = (m['imageUrl'] ?? m['photoUrl'] ?? '').toString();
        }
      }

      if (!mounted) return;
      setState(() {
        _doctorId = doctorId.isNotEmpty ? doctorId : null;
        _doctorName = doctorName.isNotEmpty ? doctorName : null;
        _doctorImage = (profileImg?.isNotEmpty ?? false) ? profileImg : (doctorImage.isNotEmpty ? doctorImage : null);
        _doctorSpecialization = (specialization ?? '').isNotEmpty ? specialization : null;
        _doctorHospital = (hospital ?? '').isNotEmpty ? hospital : null;
        _alreadyRated = already;
      });
    }
    on TimeoutException {
      _toast('Loading timed out. Check network/firestore rules.');
    } on FirebaseException catch (e) {
      _toast('Firestore error: ${e.code}');
    } catch (e) {
      _toast('Failed to load: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  Future<void> _submit() async {
    if (_alreadyRated) {
      _toast('You already submitted feedback for this session.');
      return;
    }

    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _toast('You must be logged in.');
        return;
      }

      final db = FirebaseFirestore.instance;

      // Create rating doc
      final ref = db.collection('ratings').doc();
      await ref.set({
        'id': ref.id,
        'appointmentId': widget.appointmentId,
        'doctorId': _doctorId,
        'doctorName': _doctorName ?? widget.doctorName,
        'doctorImage': _doctorImage,
        'doctorSpecialization': _doctorSpecialization,
        'doctorHospital': _doctorHospital,
        'userId': uid,
        'rating': _rating,
        'feedback': _feedback.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await db.collection('appointments').doc(widget.appointmentId).update({
        'rated': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _toast('Thanks for your feedback!');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _toast('Could not submit: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final name = _doctorName ?? widget.doctorName;

    return Scaffold(
      appBar: AppBar(title: const Text('Rate & Feedback'), backgroundColor: PBMCTheme.cardColor),
      body: _loading
          ? PBMCTheme.buildBackground(
        child: const Center(child: CircularProgressIndicator()),
      )
          : PBMCTheme.buildBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Doctor header card
            _DoctorHeaderCard(
              name: name,
              imageUrl: _doctorImage,
              specialization: _doctorSpecialization,
              hospital: _doctorHospital,
            ),
            const SizedBox(height: 16),

            Text('How was your session with $name?',
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 12),

            Slider(
              value: _rating,
              min: 1,
              max: 5,
              divisions: 8, // 0.5 steps
              label: _rating.toStringAsFixed(1),
              onChanged: (v) => setState(() => _rating = v),
            ),

            const SizedBox(height: 12),
            TextField(
              controller: _feedback,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Write feedback (optional)',
                filled: true,
              ),
            ),
            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: (_saving || _alreadyRated) ? null : _submit,
              child: _saving
                  ? const SizedBox(
                width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : Text(_alreadyRated ? 'Already submitted' : 'Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorHeaderCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final String? specialization;
  final String? hospital;

  const _DoctorHeaderCard({
    required this.name,
    this.imageUrl,
    this.specialization,
    this.hospital,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withOpacity(0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: PBMCTheme.primaryColor, width: 2),
              ),
              child: ClipOval(
                child: (imageUrl != null && imageUrl!.isNotEmpty)
                    ? Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                )
                    : const Icon(Icons.person, color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      )),
                  if ((specialization ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: Text(
                        specialization!,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  if ((hospital ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: Text(
                        hospital!,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
