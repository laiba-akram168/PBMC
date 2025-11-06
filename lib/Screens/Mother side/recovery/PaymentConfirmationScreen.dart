import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/stripe_payment_service.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:http/http.dart' as http;
import 'PurchasedPlan.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class PaymentConfirmationScreen extends StatefulWidget {
  final Map<String, dynamic> planData;
  final String nutritionistName;

  const PaymentConfirmationScreen({
    super.key,
    required this.planData,
    required this.nutritionistName,
  });

  @override
  State<PaymentConfirmationScreen> createState() =>
      _PaymentConfirmationScreenState();
}

class _PaymentConfirmationScreenState extends State<PaymentConfirmationScreen>
    with SingleTickerProviderStateMixin {
  bool _isProcessing = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final price = (widget.planData['price'] ?? 0).toDouble();
      final amountMinor = (price * 100).round().toString();

      // Create PaymentIntent on Stripe (for testing only - move to server in prod)
      final pi = await _createPaymentIntent(
        amountMinor: amountMinor,
        currency: 'pkr',
        description:
            'Purchase: ${widget.planData['planTitle'] ?? 'Recovery Plan'}',
        metadata: {'planId': widget.planData['planId'] ?? ''},
      );

      final clientSecret = pi['client_secret'] as String?;
      if (clientSecret == null || !clientSecret.contains('_secret_')) {
        throw Exception('Invalid PaymentIntent client_secret');
      }

      // Initialize and present payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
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

      // Record the purchase in Firestore so PurchasedPlansScreen will show it.
      final paymentIntentId = pi['id'] as String? ?? '';
      await StripePaymentService.savePurchaseRecord(
        planId: widget.planData['planId'] ?? '',
        nutritionistId: widget.planData['doctorId'] ?? '',
        planTitle: widget.planData['planTitle'] ?? '',
        amount: price,
        planData: widget.planData,
        paymentMethodId: paymentIntentId,
      );

      // On success
      if (mounted) {
        _showSuccessDialog();
      }
    } on StripeException catch (e) {
      log('StripeException: $e');
      if (mounted) {
        final msg = e.error.localizedMessage ?? 'Payment cancelled or failed';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: PBMCTheme.errorColor),
        );
      }
    } catch (e, st) {
      log('Payment error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: ${e.toString()}'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<Map<String, dynamic>> _createPaymentIntent({
    required String amountMinor,
    required String currency,
    String? description,
    Map<String, String>? metadata,
  }) async {
    // NOTE: For production do NOT use secret key on client. Use a secure server or cloud function.
    const secretKey =
        'sk_test_51Rwfa1JA164Omxa7R7I1VJyi6hk0TzsGjGlna29zEUP6DfvTfi1gOu8lyEBdyD2erU91tVv6JUlpG7TPWuiwoeCW0036eo6ISE';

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
        'Authorization': 'Bearer $secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Stripe PI failed: ${resp.body}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PBMCTheme.successColor.withOpacity(0.2),
                  border: Border.all(
                    color: PBMCTheme.successColor.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 50,
                  color: PBMCTheme.successColor,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Payment Successful!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.accentColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your recovery plan has been successfully purchased. You can now view it anytime.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    // Close dialog first
                    Navigator.of(context).pop();
                    // Close the payment screen and then navigate to Purchased Plans
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PurchasedPlansScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'View My Plans',
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = (widget.planData['price'] ?? 0).toDouble();
    final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';
    final fileName = widget.planData['fileName'] ?? 'N/A';
    final fileSize = ((widget.planData['fileSize'] ?? 0) / 1024)
        .toStringAsFixed(2);

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Confirm Payment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Payment info card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    PBMCTheme.primaryColor.withOpacity(0.9),
                                    PBMCTheme.secondaryColor.withOpacity(0.9),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: PBMCTheme.primaryColor.withOpacity(
                                      0.3,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Iconsax.document_text,
                                    size: 60,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    planTitle,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'By ${widget.nutritionistName}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white.withOpacity(0.9),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Plan details card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: PBMCTheme.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: PBMCTheme.dividerColor,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Plan Details',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: PBMCTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildDetailRow('File Name', fileName),
                                  _buildDetailRow('File Size', '$fileSize KB'),
                                  _buildDetailRow(
                                    'Nutritionist',
                                    widget.nutritionistName,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Payment summary card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: PBMCTheme.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: PBMCTheme.accentColor.withOpacity(0.3),
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment Summary',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: PBMCTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Plan Price',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: PBMCTheme.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        'PKR $price',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: PBMCTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total Amount',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: PBMCTheme.accentColor,
                                        ),
                                      ),
                                      Text(
                                        'PKR $price',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: PBMCTheme.accentColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Payment info
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: PBMCTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: PBMCTheme.primaryColor.withOpacity(
                                    0.3,
                                  ),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Iconsax.shield_tick,
                                    color: PBMCTheme.primaryColor,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Secure payment powered by Stripe. Your payment information is encrypted and secure.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: PBMCTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Payment button
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: PBMCTheme.cardColor,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        top: false,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: PBMCTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: PBMCTheme.primaryColor.withOpacity(0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _processPayment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Iconsax.card,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Pay PKR $price',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 15, color: PBMCTheme.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.textPrimary,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
