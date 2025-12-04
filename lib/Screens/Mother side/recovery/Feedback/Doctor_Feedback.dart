import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/core/app_settings.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class DoctorFeedbackSubmitScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;

  const DoctorFeedbackSubmitScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
  });

  @override
  State<DoctorFeedbackSubmitScreen> createState() =>
      _DoctorFeedbackSubmitScreenState();
}

class _DoctorFeedbackSubmitScreenState
    extends State<DoctorFeedbackSubmitScreen> {
  double _rating = 0;
  String _comment = '';
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  bool _isHovered = false;
  bool _showConfetti = false;
  double begin = 0.0;
  double end = 0.0;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rating <= 0) {
      _showSnackBar('Please select a rating.', isError: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('You must be logged in as a mother.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final motherDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final motherData = motherDoc.data() ?? {};
      final motherName =
          '${motherData['firstName'] ?? ''} ${motherData['lastName'] ?? ''}'
              .trim();

      await FirebaseFirestore.instance.collection('doctor_feedback').add({
        'doctorId': widget.doctorId,
        'doctorName': widget.doctorName,
        'motherId': user.uid,
        'motherName': motherName,
        'rating': _rating,
        'comment': _comment.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      setState(() => _showConfetti = true);
      _showSnackBar('Feedback submitted successfully!');
      await Future.delayed(1500.ms);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showSnackBar('Error submitting feedback: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        backgroundColor: isError
            ? PBMCTheme.errorColor
            : PBMCTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettings>(
      builder: (context, settings, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? PBMCTheme.cardColor
              : Colors.white,
          appBar: AppBar(
            title: const Text(
              'Share Your Feedback',
              style: TextStyle(color: Colors.white),
            ),
            centerTitle: true,
            backgroundColor: PBMCTheme.primaryColor,
            elevation: 0,
            iconTheme: IconThemeData(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
          body: PBMCTheme.buildBackground(
            context: context,
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Doctor Avatar with Gradient Border
                        Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    PBMCTheme.primaryColor,
                                    PBMCTheme.secondaryColor,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Container(
                                padding: EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                                child: CircleAvatar(
                                  radius: 48,
                                  backgroundColor:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? PBMCTheme.cardColor
                                      : Colors.white,
                                  child: Text(
                                    widget.doctorName.isNotEmpty
                                        ? widget.doctorName[0]
                                        : 'D',
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: PBMCTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .animate()
                            .scale(duration: 600.ms)
                            .then()
                            .shake(hz: 4), // Removed amount parameter

                        const SizedBox(height: 24),

                        // Doctor Name
                        Text(
                          'Dr. ${widget.doctorName}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? PBMCTheme.textPrimary
                                : const Color(0xFF2A1E33),
                          ),
                        ).animate().fadeIn().slideY(begin: 0.2),

                        const SizedBox(height: 8),

                        // Subtitle
                        Text(
                          'How was your experience?',
                          style: TextStyle(
                            fontSize: 16,
                            color: PBMCTheme.textSecondary,
                          ),
                        ).animate().fadeIn().slideY(begin: 0.2),

                        const SizedBox(height: 32),

                        // Rating Section
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: PBMCTheme.cardColor.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: PBMCTheme.primaryColor.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              RatingBar.builder(
                                initialRating: _rating,
                                minRating: 1,
                                allowHalfRating: true,
                                itemCount: 5,
                                itemSize: 42,
                                glowColor: Colors.amber.withOpacity(0.3),
                                glowRadius: 2,
                                itemPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                itemBuilder: (context, _) => const Icon(
                                  Icons.star_rounded,
                                  color: Colors.amber,
                                ),
                                onRatingUpdate: (r) =>
                                    setState(() => _rating = r),
                              ),
                              const SizedBox(height: 12),
                              AnimatedSwitcher(
                                duration: 300.ms,
                                child: _rating == 0
                                    ? Text(
                                        'Tap to rate your experience',
                                        style: TextStyle(
                                          color: PBMCTheme.textSecondary,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      )
                                    : Text(
                                        'You rated: ${_rating.toStringAsFixed(1)}',
                                        style: TextStyle(
                                          color: PBMCTheme.primaryColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),

                        const SizedBox(height: 32),

                        // Feedback Section
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Share Your Thoughts',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? PBMCTheme.textPrimary
                                    : const Color(0xFF2A1E33),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              maxLines: 5,
                              style: TextStyle(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? PBMCTheme.textPrimary
                                    : const Color(0xFF2A1E33),
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'What did you appreciate? What could be improved?',
                                hintStyle: TextStyle(
                                  color: PBMCTheme.textSecondary,
                                ),
                                filled: true,
                                fillColor: PBMCTheme.cardColor.withOpacity(0.8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: PBMCTheme.secondaryColor.withOpacity(
                                      0.3,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: PBMCTheme.primaryColor,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.all(16),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Please share your feedback'
                                  : null,
                              onChanged: (v) => _comment = v,
                            ),
                          ],
                        ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),

                        const SizedBox(height: 40),

                        // Submit Button
                        MouseRegion(
                          onEnter: (_) => setState(() => _isHovered = true),
                          onExit: (_) => setState(() => _isHovered = false),
                          child: AnimatedContainer(
                            duration: 300.ms,
                            transform: Matrix4.identity()
                              ..scale(_isHovered ? 1.03 : 1.0),
                            child: SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: PBMCTheme.primaryColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: _isHovered ? 6 : 3,
                                  shadowColor: PBMCTheme.primaryColor
                                      .withOpacity(0.3),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                ),
                                child: _isSubmitting
                                    ? CircularProgressIndicator(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black87,
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.thumb_up,
                                            size: 22,
                                            color: PBMCTheme.accentColor,
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Submit Your Feedback',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: PBMCTheme.accentColor,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),
                      ],
                    ),
                  ),
                ),

                // Confetti Effect
                if (_showConfetti)
                  IgnorePointer(
                    child: Container(
                      color: Colors.transparent,
                      child: Center(
                        child: Icon(
                          Icons.celebration,
                          color: Colors.amber,
                          size: 200,
                        ).animate().fadeOut(duration: 500.ms, delay: 300.ms),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
