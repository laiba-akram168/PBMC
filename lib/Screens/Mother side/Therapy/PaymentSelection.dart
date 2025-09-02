import 'dart:convert';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother side/Therapy/upcomingSession.dart';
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
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  static const _weekdayToInt = {
    'monday': 1, 'tuesday': 2, 'wednesday': 3, 'thursday': 4,
    'friday': 5, 'saturday': 6, 'sunday': 7,
  };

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
    final range = timeRange.split(splitter).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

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

    DateTime combine(DateTime d, String timeStr) {
      final t = DateFormat('h:mm a').parse(timeStr);
      return DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }

    var start = combine(base, startStr);
    var end = combine(base, endStr);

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

  Future<void> sendSessionConfirmationEmail({
    required String sendGridApiKey,
    required String doctorEmail,
    required String motherEmail,
    required String doctorName,
    required String motherName,
    required String slotLabel,
    required String method,
    required double fee,
  }) async {
    final url = Uri.parse('https://api.sendgrid.com/v3/mail/send');
    final sessionDetails = '''\nSession Confirmed!\nDoctor: $doctorName\nMother: $motherName\nDate/Slot: $slotLabel\nMethod: $method\nFee: Rs $fee\n''';
    final emailBody = {
      "personalizations": [
        {
          "to": [
            {"email": doctorEmail},
            {"email": motherEmail}
          ],
          "subject": "Upcoming Appointment Confirmed"
        }
      ],
      "from": {"email": "your_verified_sendgrid_email@example.com"},
      "content": [
        {
          "type": "text/plain",
          "value": "Your upcoming appointment is confirmed.\n$sessionDetails"
        }
      ]
    };
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $sendGridApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(emailBody),
    );
    if (response.statusCode == 202) {
      print('Emails sent successfully');
    } else {
      print('Failed to send emails: \\n${response.body}');
    }
  }

  Future<void> sendSessionConfirmationEmailJs({
    required String serviceId,
    required String templateId,
    required String publicKey,
    required String doctorEmail,
    required String motherEmail,
    required String doctorName,
    required String motherName,
    required String slotLabel,
    required String method,
    required double fee,
  }) async {
    if (doctorEmail.isEmpty || motherEmail.isEmpty) {
      print('Warning: Doctor or Mother email is empty. Email will not be sent.');
      return;
    }
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    final templateParams = {
      'doctor_email': doctorEmail,
      'mother_email': motherEmail,
      'doctor_name': doctorName,
      'mother_name': motherName,
      'slot_label': slotLabel,
      'method': method,
      'fee': fee.toString(),
      'time': DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
    };
    final body = jsonEncode({
      'service_id': serviceId,
      'template_id': templateId,
      'user_id': publicKey,
      'template_params': templateParams,
    });
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
      },
      body: body,
    );
    print('EmailJS response status: \\${response.statusCode}');
    print('EmailJS response body: \\${response.body}');
    if (response.statusCode == 200) {
      print('Emails sent successfully via EmailJS');
    } else {
      print('Failed to send emails via EmailJS: \\${response.body}');
    }
  }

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
        _showErrorSnackbar('Minimum charge is Rs ${_minChargePkr.toStringAsFixed(0)}.');
        return;
      }

      // ✅ Fetch mother name from mother-profile collection
      final profileSnap = await db.collection('mother-profile').doc(user.uid).get();
      final motherName = profileSnap.data()?['name'] ?? 'Mother';

      final (startLocal, endLocal) = _parseSlotLabelLocal(widget.slotLabel);
      final startUtc = startLocal.toUtc();
      final endUtc = endLocal.toUtc();

      final apptRef = db.collection('appointments').doc(widget.requestId);
      final reqSnap = await db.collection('therapy_requests').doc(widget.requestId).get();
      final req = (reqSnap.data() ?? <String, dynamic>{});
      final doctorImage = (req['doctorImage'] ?? '').toString();

      await apptRef.set({
        'id': apptRef.id,
        'requestId': widget.requestId,
        'doctorId': widget.doctorId,
        'doctorName': widget.doctorName,
        'doctorImage': doctorImage,
        'motherId': user.uid,
        'motherName': motherName,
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

      final minor = (widget.amount * 100).round();
      final pi = await _createPaymentIntent(
        amountMinor: minor.toString(),
        currency: 'pkr',
        description: 'PBMC appointment with ${widget.doctorName} • ${widget.slotLabel}',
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

      if (reqSnap.exists) {
        batch.set(reqSnap.reference, {'status': 'paid', 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      }

      await batch.commit();
      // --- EmailJS Email Logic ---
      final doctorSnap = await db.collection('Doctors').doc(widget.doctorId).get();
      final doctorEmail = doctorSnap.data()?['email'] ?? '';
      final doctorName = doctorSnap.data()?['name'] ?? widget.doctorName;
      final motherSnap = await db.collection('users').doc(user.uid).get();
      final motherEmail = motherSnap.data()?['email'] ?? '';
      await sendSessionConfirmationEmailJs(
        serviceId: 'service_dzwa39t',
        templateId: 'template_4ewo8lq',
        publicKey: 'POXlKVTTICiHchmzz',
        doctorEmail: doctorEmail,
        motherEmail: motherEmail,
        doctorName: doctorName,
        motherName: motherName,
        slotLabel: widget.slotLabel,
        method: widget.method,
        fee: widget.amount,
      );

      await FirebaseFirestore.instance.collection('notifications').add({
        'toUser': widget.doctorId,
        'title': 'Payment Received',
        'body': 'Payment for the appointment with ${widget.doctorName} is confirmed.',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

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
    const secretKey = 'sk_test_51Rwfa1JA164Omxa7R7I1VJyi6hk0TzsGjGlna29zEUP6DfvTfi1gOu8lyEBdyD2erU91tVv6JUlpG7TPWuiwoeCW0036eo6ISE';
    final body = {
      'amount': amountMinor,
      'currency': currency,
      'automatic_payment_methods[enabled]': 'true',
      if (description != null) 'description': description,
      if (metadata != null) for (final e in metadata.entries) 'metadata[${e.key}]': e.value,
    };

    final resp = await http.post(
      Uri.parse('https://api.stripe.com/v1/payment_intents'),
      headers: {'Authorization': 'Bearer $secretKey', 'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Stripe PI failed: ${resp.body}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  void _navigateToUpcomingSessions() {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const UpcomingSessionScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Flexible(child: Text(value, textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _payRow(String label, String value, {bool isTotal = false}) {
    final style = TextStyle(fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }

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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Appointment Details', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _detailRow('Doctor', widget.doctorName),
                        _detailRow('Session Type', widget.method),
                        _detailRow('Time Slot', widget.slotLabel),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Payment Summary', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _payRow('Consultation Fee', 'Rs $amountStr'),
                        const Divider(height: 24),
                        _payRow('Total Amount', 'Rs $amountStr', isTotal: true),
                        if (showMinNote) ...[
                          const SizedBox(height: 8),
                          const Text('Note: Stripe minimum is ~Rs 150 in PKR.', style: TextStyle(color: Colors.red)),
                        ],
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.lock),
                    onPressed: _paying ? null : _makePayment,
                    label: Text(_paying ? 'Processing...' : 'Pay Securely'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
