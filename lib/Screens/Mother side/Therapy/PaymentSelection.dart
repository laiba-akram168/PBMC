import 'dart:convert';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/upcomingSession.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:uuid/uuid.dart';

class PaymentSelectionScreen extends StatefulWidget {
  final String requestId;
  final String doctorId;
  final String doctorName;
  final double amount;
  final String slotLabel;
  final String method;

  const PaymentSelectionScreen({
    super.key,
    required this.requestId,
    required this.doctorId,
    required this.doctorName,
    required this.amount,
    required this.slotLabel,
    required this.method,
  });

  @override
  State<PaymentSelectionScreen> createState() => _PaymentSelectionScreenState();
}

class _PaymentSelectionScreenState extends State<PaymentSelectionScreen>
    with SingleTickerProviderStateMixin {
  // ⚠️ For production move this to your backend.
  final String _secretKey =
      'sk_test_51Rwfa1JA164Omxa7R7I1VJyi6hk0TzsGjGlna29zEUP6DfvTfi1gOu8lyEBdyD2erU91tVv6JUlpG7TPWuiwoeCW0036eo6ISE';

  static const double _minChargePkr = 150.0;

  bool _paying = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String? _clientSecret;

  @override
  void initState() {
    super.initState();
    _animationController =
    AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _fadeAnimation =
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ---------- Slot parsing helpers ----------
  static const _weekdayToInt = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  /// "Thursday 09:00 AM – 09:30 AM" -> next local start/end
  (DateTime, DateTime) _parseSlotLabelLocal(String label) {
    final parts = label.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) {
      final now = DateTime.now();
      return (now, now.add(const Duration(minutes: 30)));
    }

    final dayStr = parts.first.toLowerCase();
    final weekday = _weekdayToInt[dayStr];

    final timeRange = label.substring(parts.first.length).trim();
    final splitter = RegExp(r'(–|-|to)');
    final range = timeRange
        .split(splitter)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    String startStr, endStr;
    if (range.length >= 2) {
      startStr = range[0];
      endStr = range[1];
    } else {
      startStr = timeRange;
      endStr = _addMinutesToTimeString(timeRange, 30);
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysAhead = ((weekday ?? now.weekday) - now.weekday) % 7;
    var base = today.add(Duration(days: daysAhead));

    DateTime _combine(DateTime d, String timeStr) {
      final t = DateFormat('h:mm a').parse(timeStr);
      return DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }

    var start = _combine(base, startStr);
    var end = _combine(base, endStr);

    if (daysAhead == 0 && start.isBefore(now)) {
      start = start.add(const Duration(days: 7));
      end = end.add(const Duration(days: 7));
    }

    return (start, end);
  }

  static String _addMinutesToTimeString(String time, int minutes) {
    final dt = DateFormat('h:mm a').parse(time);
    return DateFormat('h:mm a').format(dt.add(Duration(minutes: minutes)));
  }

  // ---------- Payment flow ----------
  Future<void> _makePayment() async {
    if (_paying) return;
    setState(() => _paying = true);

    try {
      final db = FirebaseFirestore.instance;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showErrorSnackbar('You must be logged in to pay.');
        return;
      }
      if (widget.amount < _minChargePkr) {
        _showErrorSnackbar(
            'Minimum charge is Rs ${_minChargePkr.toStringAsFixed(0)}.');
        return;
      }

      // Parse slot and convert to UTC for storage
      final (startLocal, endLocal) = _parseSlotLabelLocal(widget.slotLabel);
      final startUtc = startLocal.toUtc();
      final endUtc = endLocal.toUtc();

      // ✅ Always create/update the parent appointment FIRST.
      // Use requestId as the document id to keep it idempotent.
      final apptRef = db.collection('appointments').doc(widget.requestId);

      // Fetch request (doctor image etc.) — may not exist in some flows
      final reqSnap =
      await db.collection('therapy_requests').doc(widget.requestId).get();
      final req = (reqSnap.data() ?? <String, dynamic>{});
      final doctorImage = (req['doctorImage'] ?? '').toString();

      await apptRef.set({
        'id': apptRef.id,
        'requestId': widget.requestId,
        'doctorId': widget.doctorId,
        'doctorName': widget.doctorName,
        'doctorImage': doctorImage,
        'motherId': user.uid,
        'motherName': (user.displayName ?? '').toString(),
        'slotLabel': widget.slotLabel,
        'method': widget.method,
        'fee': widget.amount,
        'status': 'awaiting_payment',
        'scheduledAt': FieldValue.serverTimestamp(),
        'startAt': Timestamp.fromDate(startUtc),
        'endAt': Timestamp.fromDate(endUtc),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Create PaymentIntent (test: client side; prod: your server)
      final minor = (widget.amount * 100).round();
      final pi = await _createPaymentIntent(
        amountMinor: minor.toString(),
        currency: 'pkr',
        description:
        'PBMC appointment with ${widget.doctorName} • ${widget.slotLabel}',
        metadata: {'requestId': widget.requestId, 'doctorId': widget.doctorId},
      );

      _clientSecret = pi['client_secret'] as String?;
      if (_clientSecret == null || !_clientSecret!.contains('_secret_')) {
        throw Exception('Failed to create PaymentIntent.');
      }

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: _clientSecret!,
          merchantDisplayName: 'PBMC',
          style: ThemeMode.system,
          googlePay: const PaymentSheetGooglePay(
            merchantCountryCode: 'PK',
            currencyCode: 'PKR',
            testEnv: true,
          ),
          allowsDelayedPaymentMethods: true,
        ),
      );

      await Stripe.instance.presentPaymentSheet();

      // ✅ Record payment under the appointment + mark appointment scheduled
      final roomId = const Uuid().v4();
      final payRef = apptRef.collection('payments').doc();

      final batch = db.batch();
      batch.set(payRef, {
        'id': payRef.id,
        'appointmentId': apptRef.id,
        'requestId': widget.requestId,
        'amount': widget.amount,
        'currency': 'PKR',
        'status': 'succeeded',
        'provider': 'stripe',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        apptRef,
        {
          'status': 'scheduled',
          'roomId': roomId,
          'paidAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Update therapy_requests **only if it exists** to avoid not-found
      if (reqSnap.exists) {
        batch.set(
          reqSnap.reference,
          {'status': 'paid', 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      }

      await batch.commit();

      if (!mounted) return;
      _showSuccessSnackbar('Payment succeeded');
      _navigateToUpcomingSessions();
    } on StripeException catch (e) {
      log('StripeException: $e');
      _showErrorSnackbar(e.error.localizedMessage ?? 'Stripe error.');
    } catch (e) {
      log('Payment error: $e');
      _showErrorSnackbar('Payment error: $e');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<Map<String, dynamic>> _createPaymentIntent({
    required String amountMinor,
    required String currency,
    String? description,
    Map<String, String>? metadata,
  }) async {
    final body = {
      'amount': amountMinor,
      'currency': currency,
      'automatic_payment_methods[enabled]': 'true',
      if (description != null) 'description': description,
      if (metadata != null)
        for (final e in metadata.entries) 'metadata[${e.key}]': e.value,
    };

    final resp = await http.post(
      Uri.parse('https://api.stripe.com/v1/payment_intents'),
      headers: {
        'Authorization': 'Bearer $_secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      log('Stripe create PI failed: ${resp.statusCode} ${resp.body}');
      throw Exception('Failed to create PaymentIntent: ${resp.body}');
    }

    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  // ---------- UI helpers ----------
  void _navigateToUpcomingSessions() {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const UpcomingSessionScreen(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
          (_) => false,
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final amountStr = widget.amount.toStringAsFixed(0);
    final theme = Theme.of(context);
    final showMinNote = widget.amount < _minChargePkr;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: PBMCTheme.buildBackground(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Appointment Details',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _detailRow('Doctor', widget.doctorName),
                        _detailRow('Session Type', widget.method),
                        _detailRow('Time Slot', widget.slotLabel),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Payment Summary',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _payRow('Consultation Fee', 'Rs $amountStr'),
                        const Divider(height: 24),
                        _payRow('Total Amount', 'Rs $amountStr', isTotal: true),
                        if (showMinNote) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Note: Stripe requires a minimum charge of about Rs 150 in PKR.',
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _paying ? null : _makePayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 2,
                    ),
                    child: _paying
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                        : const Text(
                      'PAY NOW',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? Colors.black87 : Colors.grey[700],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: isTotal ? PBMCTheme.primaryColor : Colors.black87,
          ),
        ),
      ],
    );
  }
}
