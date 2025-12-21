import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'Dashboard.dart';

class RatingScreen extends StatefulWidget {
  final String? appointmentId;
  final String? requestId;
  final String? doctorNameHint;

  const RatingScreen({
    super.key,
    this.appointmentId,
    this.requestId,
    this.doctorNameHint,
  });

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  double _rating = 4.0;
  final _feedback = TextEditingController();
  bool _saving = false;
  bool _loading = true;
  bool _alreadyRated = false;

  String? _appointmentId;
  String? _doctorId;
  String? _doctorName;
  String? _doctorImage;
  String? _doctorSpecialization;
  String? _doctorHospital;
  String? _status;
  bool _canRate = true;

  @override
  void initState() {
    super.initState();
    _loadAppointmentAndDoctor();
  }

  Future<void> _loadAppointmentAndDoctor() async {
    final db = FirebaseFirestore.instance;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _toast('You must be logged in.');
        return;
      }

      Map<String, dynamic>? appt;
      String? apptId;

      final apptIdArg = (widget.appointmentId ?? '').trim();
      final reqIdArg = (widget.requestId ?? '').trim();

      if (apptIdArg.isNotEmpty) {
        final snap = await db.collection('appointments').doc(apptIdArg).get();
        if (snap.exists) {
          appt = snap.data();
          apptId = snap.id;
        }
      }

      if (appt == null && reqIdArg.isNotEmpty) {
        final q = await db
            .collection('appointments')
            .where('requestId', isEqualTo: reqIdArg)
            .get();
        if (q.docs.isNotEmpty) {
          final d = q.docs.first;
          appt = d.data();
          apptId = d.id;
        }
      }

      if (appt == null) {
        final q = await db
            .collection('appointments')
            .where('motherId', isEqualTo: uid)
            .where('status', isEqualTo: 'completed')
            .get();
        if (q.docs.isNotEmpty) {
          final d = q.docs.first;
          appt = d.data();
          apptId = d.id;
        }
      }

      if (appt == null || apptId == null) {
        _toast('Appointment not found.');
        return;
      }

      _appointmentId = apptId;
      _status = (appt['status'] ?? '').toString().toLowerCase();
      _canRate = _status == 'completed';

      // Check if enough time has passed since session ended (minimum 30 minutes)
      if (_canRate) {
        final completedAt = appt['completedAt'] ?? appt['endedAt'] ?? appt['updatedAt'];
        if (completedAt != null) {
          DateTime? completionTime;
          if (completedAt is Timestamp) {
            completionTime = completedAt.toDate();
          } else if (completedAt is DateTime) {
            completionTime = completedAt;
          }
          
          if (completionTime != null) {
            final timeSinceCompletion = DateTime.now().difference(completionTime);
            const minimumWaitTime = Duration(minutes: 30);
            
            if (timeSinceCompletion < minimumWaitTime) {
              _canRate = false;
            }
          }
        }
      }

      if (!_canRate) {
        _toast(
          'This session is not completed yet. You can only rate completed sessions.',
        );
      }

      _alreadyRated = (appt['rated'] == true);
      if (!_alreadyRated) {
        final prior = await db
            .collection('ratings')
            .where('appointmentId', isEqualTo: _appointmentId)
            .get();
        _alreadyRated = prior.docs.isNotEmpty;
      }

      final doctorId = (appt['doctorId'] ?? '').toString();
      String doctorName = (appt['doctorName'] ?? '').toString();
      String doctorImage = (appt['doctorImage'] ?? '').toString();

      String? specialization, hospital, profileImg;
      if (doctorId.isNotEmpty) {
        // ... [Keep your existing doctor data loading logic] ...
      }

      if (doctorName.trim().isEmpty) {
        doctorName = (widget.doctorNameHint ?? '').trim();
      }

      if (!mounted) return;
      setState(() {
        _doctorId = doctorId.isNotEmpty ? doctorId : null;
        _doctorName = doctorName.isNotEmpty ? doctorName : 'Doctor';
        _doctorImage = doctorImage.isNotEmpty ? doctorImage : null;
        _doctorSpecialization = specialization;
        _doctorHospital = hospital;
      });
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
    if (!_canRate) {
      _toast('Only completed sessions can be rated.');
      return;
    }
    if (_appointmentId == null) {
      _toast('No appointment to rate.');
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
      final ref = db.collection('ratings').doc();

      await ref.set({
        'id': ref.id,
        'appointmentId': _appointmentId,
        'doctorId': _doctorId,
        'doctorName': _doctorName,
        'doctorImage': _doctorImage,
        'doctorSpecialization': _doctorSpecialization,
        'doctorHospital': _doctorHospital,
        'motherId': uid,
        'rating': _rating,
        'feedback': _feedback.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'sourceCollection': 'appointments',
      });

      await db.collection('appointments').doc(_appointmentId).update({
        'rated': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _toast('Thanks for your feedback!');

      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final didPop = await Navigator.of(
          context,
          rootNavigator: true,
        ).maybePop(true);
        if (!didPop && context.mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MotherTherapyHomeScreen()),
            (route) => false,
          );
        }
      });
    } catch (e) {
      _toast('Could not submit: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: PBMCTheme.primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Rate Your Session',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? PBMCTheme.cardColor
                : Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            centerTitle: true,
          ),
          body: PBMCTheme.buildBackground(
            context: context,
            child: Container(
              // decoration: BoxDecoration(
              //   gradient: LinearGradient(
              //     begin: Alignment.topCenter,
              //     end: Alignment.bottomCenter,
              //     colors: [
              //       PBMCTheme.cardColor.withOpacity(0.9),
              //       PBMCTheme.cardColor.withOpacity(0.7),
              //       PBMCTheme.cardColor.withOpacity(0.5),
              //     ],
              //   ),
              // ),
              child: SafeArea(
                child: _loading
                    ? Center(
                        child:
                            CircularProgressIndicator(
                                  color: PBMCTheme.primaryColor,
                                  strokeWidth: 2,
                                )
                                .animate(
                                  onPlay: (controller) => controller.repeat(),
                                )
                                .rotate(duration: 1.seconds),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // Doctor Card
                            _DoctorCard(
                                  name:
                                      _doctorName ??
                                      widget.doctorNameHint ??
                                      'Doctor',
                                  imageUrl: _doctorImage,
                                  specialization: _doctorSpecialization,
                                  hospital: _doctorHospital,
                                )
                                .animate()
                                .fadeIn(duration: 500.ms)
                                .slideY(begin: 0.1),

                            const SizedBox(height: 24),

                            if (!_canRate)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.orange.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.schedule,
                                      color: Colors.orange[300],
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'You can rate this session 30 minutes after it ends.',
                                        style: TextStyle(
                                          color:
                                              Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : Colors.black87,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(),

                            const SizedBox(height: 24),

                            // Rating Section
                            Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'How was your session?',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 16),

                                      // Star Rating
                                      StarRating(
                                        value: _rating,
                                        onChanged: (v) =>
                                            setState(() => _rating = v),
                                        size: 40,
                                        allowHalf: true,
                                        semanticLabel:
                                            'Rating for ${_doctorName}',
                                      ),

                                      const SizedBox(height: 16),

                                      // Rating Value
                                      Text(
                                        '${_rating.toStringAsFixed(1)}/5.0',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.amber,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                .animate()
                                .fadeIn(delay: 200.ms)
                                .slideY(begin: 0.1),

                            const SizedBox(height: 24),

                            // Feedback Section
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Share your experience (optional)',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _feedback,
                                    maxLines: 4,
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          'What did you like about the session? How can we improve?',
                                      hintStyle: TextStyle(
                                        color: Colors.white70,
                                      ),
                                      filled: true,
                                      fillColor: Colors.white.withOpacity(0.05),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.all(16),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),

                            const Spacer(),

                            // Submit Button
                            SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed:
                                        (_saving || _alreadyRated || !_canRate)
                                        ? null
                                        : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: PBMCTheme.primaryColor,
                                      foregroundColor:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black87,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      elevation: 2,
                                    ),
                                    child: _saving
                                        ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                _alreadyRated
                                                    ? Icons.check_circle
                                                    : Icons.star,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                _alreadyRated
                                                    ? 'Feedback Submitted'
                                                    : (!_canRate
                                                          ? 'Cannot Rate Now'
                                                          : 'Submit Feedback'),
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                )
                                .animate()
                                .fadeIn(delay: 600.ms)
                                .slideY(begin: 0.1),
                          ],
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

class _DoctorCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final String? specialization;
  final String? hospital;

  const _DoctorCard({
    required this.name,
    this.imageUrl,
    this.specialization,
    this.hospital,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Doctor Avatar
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: PBMCTheme.primaryColor, width: 2),
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.primaryColor.withOpacity(0.8),
                  PBMCTheme.primaryColor.withOpacity(0.6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ClipOval(
              child: (imageUrl != null && imageUrl!.isNotEmpty)
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.person,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                        size: 30,
                      ),
                    )
                  : Icon(
                      Icons.person,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                      size: 30,
                    ),
            ),
          ),
          const SizedBox(width: 16),

          // Doctor Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (specialization != null && specialization!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      specialization!,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (hospital != null && hospital!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      hospital!,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StarRating extends StatelessWidget {
  final double value;
  final double size;
  final bool allowHalf;
  final ValueChanged<double> onChanged;
  final String? semanticLabel;

  const StarRating({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 28,
    this.allowHalf = true,
    this.semanticLabel,
  });

  double _clampToStep(double v) {
    final step = allowHalf ? 0.5 : 1.0;
    final rounded = (v / step).round() * step;
    return rounded.clamp(1.0, 5.0);
  }

  double _calcLocalValue(Offset localPos, double width) {
    final ratio = (localPos.dx / width).clamp(0, 1);
    final raw = ratio * 5.0;
    return _clampToStep(raw <= 0.5 ? 1.0 : raw);
  }

  @override
  Widget build(BuildContext context) {
    Widget stars() {
      final icons = <Widget>[];
      for (int i = 1; i <= 5; i++) {
        final diff = value - i;
        IconData icon;
        Color color;

        if (value >= i) {
          icon = Icons.star;
          color = Colors.amber;
        } else if (allowHalf && diff > -1 && diff <= -0.5) {
          icon = Icons.star_half;
          color = Colors.amber;
        } else {
          icon = Icons.star_border;
          color = Colors.amber.withOpacity(0.5);
        }

        icons.add(Icon(icon, size: size, color: color));
        if (i < 5) icons.add(const SizedBox(width: 8));
      }
      return Row(mainAxisSize: MainAxisSize.min, children: icons);
    }

    return Semantics(
      label: semanticLabel ?? 'Rating',
      value: value.toStringAsFixed(1),
      slider: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth == double.infinity
              ? (size * 5 + 8 * 4)
              : constraints.maxWidth;

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: (d) {
              final box = context.findRenderObject() as RenderBox?;
              if (box == null) return;
              final local = box.globalToLocal(d.globalPosition);
              onChanged(_calcLocalValue(local, width));
            },
            onHorizontalDragUpdate: (d) {
              final box = context.findRenderObject() as RenderBox?;
              if (box == null) return;
              final local = box.globalToLocal(d.globalPosition);
              onChanged(_calcLocalValue(local, width));
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: width),
              child: stars(),
            ),
          );
        },
      ),
    );
  }
}
