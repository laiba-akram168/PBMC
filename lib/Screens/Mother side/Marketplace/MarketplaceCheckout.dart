import 'dart:convert';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

/// A complete Stripe PaymentSheet checkout screen for the marketplace.
///
/// Modeled after your existing PaymentSelection flow. It:
/// - Shows an order summary (items, qty, price)
/// - Lets user enter a delivery address
/// - Supports Card + Google Pay (test) via PaymentSheet
/// - Creates a PaymentIntent (server-side recommended; demo uses secret here)
/// - On success, saves an order to Firestore and clears the user's cart doc
///
/// Usage:
/// Navigator.push(
///   context,
///   MaterialPageRoute(
///     builder: (_) => MarketplaceCheckout(
///       cartItems: yourCartList, // List<Map<String, dynamic>>
///       totalAmount: yourCartTotal, // double
///       prefilledAddress: deliveryAddressFromCart, // optional
///     ),
///   ),
/// );
class MarketplaceCheckout extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double totalAmount;
  final String? prefilledAddress;

  const MarketplaceCheckout({
    super.key,
    required this.cartItems,
    required this.totalAmount,
    this.prefilledAddress,
  });

  @override
  State<MarketplaceCheckout> createState() => _MarketplaceCheckoutState();
}

class _MarketplaceCheckoutState extends State<MarketplaceCheckout> {
  final _addrCtrl = TextEditingController();
  bool _isPaying = false;
  String? _clientSecret;
  String _selectedMethod = 'card'; // 'card' | 'google_pay'

  @override
  void initState() {
    super.initState();
    _addrCtrl.text = widget.prefilledAddress ?? '';
  }

  @override
  void dispose() {
    _addrCtrl.dispose();
    super.dispose();
  }

  String get _currency => 'PKR';

  int get _amountMinor => (widget.totalAmount * 100).round();

  Future<Map<String, dynamic>> _createPaymentIntent({
    required int amountMinor,
    required String currency,
    Map<String, String>? metadata,
    String? description,
  }) async {
    // --------------- IMPORTANT ---------------
    // For production, NEVER keep your Stripe secret in the app.
    // Create the PaymentIntent on your server / Cloud Function instead
    // and return the client_secret to the app.
    const String secretKey =
        'sk_test_51Rwfa1JA164Omxa7R7I1VJyi6hk0TzsGjGlna29zEUP6DfvTfi1gOu8lyEBdyD2erU91tVv6JUlpG7TPWuiwoeCW0036eo6ISE';

    final body = {
      'amount': amountMinor.toString(),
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
      log('PI error: ${resp.body}');
      throw Exception('Failed to create PaymentIntent');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<void> _initPaymentSheet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final pi = await _createPaymentIntent(
      amountMinor: _amountMinor,
      currency: _currency,
      description: 'PBMC Marketplace Order',
      metadata: {'uid': uid},
    );
    _clientSecret = pi['client_secret'] as String?;
    if (_clientSecret == null || !_clientSecret!.contains('_secret_')) {
      throw Exception('Invalid client_secret');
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
  }

  Future<void> _presentPaymentSheet() async {
    await Stripe.instance.presentPaymentSheet();
  }

  Future<void> _handlePay() async {
    if (_isPaying) return;
    if (widget.cartItems.isEmpty) {
      _snack('Your cart is empty.');
      return;
    }
    if (_addrCtrl.text.trim().isEmpty) {
      _snack('Please enter a delivery address.');
      return;
    }
    setState(() => _isPaying = true);

    try {
      // 1) init PaymentSheet
      await _initPaymentSheet();

      // 2) Show sheet
      await _presentPaymentSheet();

      // 3) On success => save order + clear cart
      await _saveOrderAndClearCart();

      if (mounted) {
        _showSuccessDialog();
      }
    } on StripeException catch (e) {
      log('StripeException: $e');
      _snack(e.error.message ?? 'Payment cancelled');
    } catch (e) {
      log('PAY ERROR: $e');
      _snack('Payment failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<void> _saveOrderAndClearCart() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final order = {
      'userId': user.uid,
      'items': widget.cartItems,
      'total': widget.totalAmount,
      'deliveryAddress': _addrCtrl.text.trim(),
      'status': 'confirmed',
      'timestamp': FieldValue.serverTimestamp(),
    };

    final batch = FirebaseFirestore.instance.batch();
    final ordersCol = FirebaseFirestore.instance.collection('orders');
    batch.set(ordersCol.doc(), order);

    // Clear the user's cart doc if you store it like 'user_carts/{uid}'
    final cartDoc =
        FirebaseFirestore.instance.collection('user_carts').doc(user.uid);
    batch.set(
        cartDoc,
        {
          'items': [],
          'lastUpdated': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));

    await batch.commit();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showSuccessDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Payment successful 🎉'),
        content: const Text('Your order has been placed and is on its way.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          )
        ],
      ),
    ).then((_) => Navigator.pop(context));
  }


  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Order Summary',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...widget.cartItems.map((item) {
                  final name = item['name']?.toString() ?? 'Item';
                  final qty = (item['quantity'] ?? 1) as int;
                  final price = (item['price'] ?? 0).toDouble();
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(name),
                    subtitle: Text('x$qty'),
                    trailing: Text(fmt.format(price * qty)),
                  );
                }),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(fmt.format(widget.totalAmount),
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Delivery Address',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                TextField(
                  controller: _addrCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'House, Street, City, Phone',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Payment Method',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'card', label: Text('Card')),
                    ButtonSegment(
                        value: 'google_pay', label: Text('Google Pay (Test)')),
                  ],
                  selected: <String>{_selectedMethod},
                  onSelectionChanged: (s) {
                    setState(() => _selectedMethod = s.first);
                  },
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isPaying ? null : _handlePay,
                  child: _isPaying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('Pay ${fmt.format(widget.totalAmount)}'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
