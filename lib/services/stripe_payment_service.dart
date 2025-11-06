import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

/// Service class to handle Stripe payments and related functionality.
class StripePaymentService {
  /// Private constructor to prevent instantiation.
  const StripePaymentService._();

  /// Stripe publishable key for authentication.
  static const String publishableKey =
      'pk_test_51OE7B2BQEIBsglnxfwM3lm2ff5iOOzRBVOJQ3KNaxoYb5kHZAsyyTDeqRJclDJFv7U2YmSgfbBXBYeNDPOPRhLBk00CSbhdWJd';

  /// Initialize Stripe configuration.
  static Future<void> initialize() async {
    try {
      Stripe.publishableKey = publishableKey;
      await Stripe.instance.applySettings();
    } catch (e) {
      throw Exception('Failed to initialize Stripe: $e');
    }
  }

  static Future<bool> makePayment({
    required BuildContext context,
    required int amount,
    required String currency,
    required String planId,
    required String nutritionistId,
    required String planTitle,
    required Map<String, dynamic> planData,
  }) async {
    return processPayment(
      context: context,
      amount: amount,
      currency: currency,
      planId: planId,
      nutritionistId: nutritionistId,
      planTitle: planTitle,
      planData: planData,
    );
  }

  /// Process payment using Stripe SDK.
  static Future<bool> processPayment({
    required BuildContext context,
    required int amount, // amount in smallest currency unit (e.g. cents)
    required String currency,
    required String planId,
    required String nutritionistId,
    required String planTitle,
    required Map<String, dynamic> planData,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Configure test card details
      await Stripe.instance.dangerouslyUpdateCardDetails(
        CardDetails(
          number: '4242424242424242',
          expirationMonth: 12,
          expirationYear: 2034,
          cvc: '123',
        ),
      );

      // Create a payment method
      final paymentMethod = await Stripe.instance.createPaymentMethod(
        params: const PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(),
        ),
      );

      // Initialize the payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          merchantDisplayName: 'PBMC - Recovery Plans',
          style: ThemeMode.system,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Colors.purple,
              background: Color(0xFFF7F7F7),
              componentBackground: Color(0xFFFFFFFF),
            ),
          ),
        ),
      );

      // Present payment sheet
      await Stripe.instance.presentPaymentSheet();

      // Save successful purchase to Firestore
      await _savePurchaseToFirestore(
        planId: planId,
        nutritionistId: nutritionistId,
        planTitle: planTitle,
        amount: amount / 100, // convert cents to actual currency
        planData: planData,
        paymentMethodId: paymentMethod.id,
      );

      // Show success message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment successful!'),
            backgroundColor: Colors.green,
          ),
        );
      }

      return true;
    } on StripeException catch (e) {
      debugPrint('Stripe error: ${e.error.localizedMessage}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment cancelled: ${e.error.localizedMessage}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    } catch (e) {
      debugPrint('Payment error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// Save successful purchase to Firestore.
  static Future<void> _savePurchaseToFirestore({
    required String planId,
    required String nutritionistId,
    required String planTitle,
    required double amount,
    required Map<String, dynamic> planData,
    required String paymentMethodId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final motherId = user.uid;
    final batch = FirebaseFirestore.instance.batch();

    // 1. Save to purchased_plans
    final purchaseRef = FirebaseFirestore.instance
        .collection('purchased_plans')
        .doc();
    batch.set(purchaseRef, {
      'motherId': motherId,
      'nutritionistId': nutritionistId,
      'nutritionistName': planData['doctorName'] ?? 'Unknown',
      'planId': planId,
      'planTitle': planTitle,
      'planDescription': planData['description'] ?? '',
      'price': amount,
      'fileName': planData['fileName'] ?? '',
      'fileUrl': planData['fileUrl'] ?? '',
      'status': 'completed',
      'paymentMethodId': paymentMethodId,
      'paymentStatus': 'paid',
      'timestamp': FieldValue.serverTimestamp(),
    });

    // 2. Record earnings for nutritionist
    final earningRef = FirebaseFirestore.instance
        .collection('doctor_earnings')
        .doc(nutritionistId)
        .collection('transactions')
        .doc();
    batch.set(earningRef, {
      'amount': amount,
      'motherId': motherId,
      'planId': planId,
      'planTitle': planTitle,
      'paymentMethodId': paymentMethodId,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'completed',
    });

    // 3. Send notification to mother
    final notificationRef = FirebaseFirestore.instance
        .collection('notifications')
        .doc();
    batch.set(notificationRef, {
      'userId': motherId,
      'title': 'Recovery Plan Purchased',
      'message': 'You successfully purchased: $planTitle',
      'type': 'purchase_success',
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });

    // 4. Send notification to nutritionist
    final nutritionistNotifRef = FirebaseFirestore.instance
        .collection('notifications')
        .doc();
    batch.set(nutritionistNotifRef, {
      'userId': nutritionistId,
      'title': 'New Plan Purchase',
      'message': 'A mother purchased your plan: $planTitle',
      'type': 'plan_purchased',
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });

    await batch.commit();
  }

  /// Public helper to save a purchase record. Useful when Payment is handled outside
  /// this service (for example using PaymentSheet). This simply delegates to the
  /// private `_savePurchaseToFirestore` implementation.
  static Future<void> savePurchaseRecord({
    required String planId,
    required String nutritionistId,
    required String planTitle,
    required double amount,
    required Map<String, dynamic> planData,
    required String paymentMethodId,
  }) async {
    await _savePurchaseToFirestore(
      planId: planId,
      nutritionistId: nutritionistId,
      planTitle: planTitle,
      amount: amount,
      planData: planData,
      paymentMethodId: paymentMethodId,
    );
  }

  /// Check if a plan has been purchased by the current user.
  static Future<bool> isPlanPurchased(String planId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      final snapshot = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: user.uid)
          .where('planId', isEqualTo: planId)
          .where('paymentStatus', isEqualTo: 'paid')
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking purchase status: $e');
      return false;
    }
  }

  /// Get purchase details for a plan.
  static Future<Map<String, dynamic>?> getPurchaseDetails(String planId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;

      final snapshot = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: user.uid)
          .where('planId', isEqualTo: planId)
          .where('paymentStatus', isEqualTo: 'paid')
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.data();
      }
      return null;
    } catch (e) {
      debugPrint('Error getting purchase details: $e');
      return null;
    }
  }
}
