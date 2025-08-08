import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MotherFeedbackScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;

  const MotherFeedbackScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
  });

  @override
  State<MotherFeedbackScreen> createState() => _MotherFeedbackScreenState();
}

class _MotherFeedbackScreenState extends State<MotherFeedbackScreen> {
  double _rating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;
  bool _isHovered = false;

  Future<void> _submitFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showCenteredSnackBar("You must be logged in as a mother", isError: true);
      return;
    }

    if (_rating == 0) {
      _showCenteredSnackBar("Please select a rating", isError: true);
      return;
    }

    if (_commentController.text.trim().isEmpty) {
      _showCenteredSnackBar("Please write your feedback", isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final motherData = motherSnapshot.data();
      final motherName = motherData?['name'] ?? 'Mother';

      await FirebaseFirestore.instance.collection('doctor_feedback').add({
        'doctorId': widget.doctorId,
        'doctorName': widget.doctorName,
        'motherId': user.uid,
        'motherName': motherName,
        'rating': _rating,
        'comment': _commentController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      _showCenteredSnackBar("Feedback submitted successfully!");
      await Future.delayed(500.ms);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showCenteredSnackBar("Error submitting feedback: $e", isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showCenteredSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: isError ? PBMCTheme.errorColor : PBMCTheme.successColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height * 0.4,
          left: 20,
          right: 20,
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Share Your Feedback'),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Doctor Avatar and Name
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PBMCTheme.primaryColor,
                    PBMCTheme.secondaryColor,
                  ],
                ),
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: PBMCTheme.cardColor,
                child: Text(
                  widget.doctorName.substring(0, 1),
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.primaryColor,
                  ),
                ),
              ),
            ).animate().scale(duration: 600.ms).then().shake(),

            const SizedBox(height: 20),

            // Doctor Name
            Text(
              widget.doctorName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ).animate().fadeIn().slideY(),

            const SizedBox(height: 8),

            // Prompt Text
            Text(
              "How was your experience?",
              style: TextStyle(
                fontSize: 16,
                color: PBMCTheme.textSecondary,
              ),
            ).animate().fadeIn().slideY(),

            const SizedBox(height: 30),

            // Star Rating
            RatingBar.builder(
              initialRating: _rating,
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: true,
              itemCount: 5,
              itemSize: 40,
              itemPadding: const EdgeInsets.symmetric(horizontal: 4),
              itemBuilder: (context, _) => const Icon(
                Icons.star,
                color: Colors.amber,
              ),
              glowColor: Colors.amber.withOpacity(0.3),
              glowRadius: 2,
              onRatingUpdate: (rating) {
                setState(() => _rating = rating);
              },
            )
                .animate()
                .fadeIn(delay: 200.ms)
                .slideY(begin: 0.2, curve: Curves.easeOut),

            const SizedBox(height: 40),

            // Feedback Form
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Your Feedback",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ).animate().fadeIn().slideX(begin: -0.1),

                const SizedBox(height: 12),

                TextFormField(
                  controller: _commentController,
                  maxLines: 5,
                  style: TextStyle(color: PBMCTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: "Tell us about your experience...",
                    hintStyle: TextStyle(color: PBMCTheme.textSecondary),
                    filled: true,
                    fillColor: PBMCTheme.cardColor.withOpacity(0.8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: PBMCTheme.secondaryColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: PBMCTheme.secondaryColor,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
              ],
            ),

            const SizedBox(height: 40),

            // Submit Button
            MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: AnimatedContainer(
                duration: 300.ms,
                transform: Matrix4.identity()
                  ..scale(_isHovered ? 1.02 : 1.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitFeedback,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 3,
                      shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
                    ),
                    child: _isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.send, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          "Submit Feedback",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.accentColor,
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
    );
  }
}