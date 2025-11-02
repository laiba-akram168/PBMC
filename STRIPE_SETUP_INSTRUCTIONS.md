# Stripe Payment Integration - Setup Instructions

## Overview
Your PBMC app now has full Stripe payment integration for recovery plan purchases. Mothers must pay through Stripe before they can view diet plans.

## Features Implemented
- Secure Stripe payment processing
- Payment verification before viewing plans
- "Locked" state for unpaid plans
- "Purchased" badge for paid plans
- Cloud Functions backend for payment intent creation
- Real-time payment status tracking

---

## Setup Steps

### 1. Get Your Stripe API Keys

1. Go to [Stripe Dashboard](https://dashboard.stripe.com/)
2. Sign up or log in to your Stripe account
3. Navigate to **Developers** → **API Keys**
4. Copy the following keys:
   - **Publishable Key** (starts with `pk_test_` or `pk_live_`)
   - **Secret Key** (starts with `sk_test_` or `sk_live_`)

> **Note**: Use **Test Mode** keys during development and **Live Mode** keys for production.

---

### 2. Configure Stripe in Your Flutter App

Open `lib/services/stripe_payment_service.dart` and update:

```dart
// Line 8 - Replace with your publishable key
static const String publishableKey = 'pk_test_YOUR_KEY_HERE';

// Line 11 - Replace with your Cloud Functions URL
static const String backendUrl = 'https://YOUR_PROJECT_ID-YOUR_REGION.cloudfunctions.net';
```

**Example**:
```dart
static const String publishableKey = 'pk_test_51A1B2C3D4E5F6G7H8I9J0';
static const String backendUrl = 'https://pbmc-app-12345-asia-south1.cloudfunctions.net';
```

---

### 3. Configure Stripe in Firebase Cloud Functions

1. Open your terminal and navigate to the `functions` directory:
   ```bash
   cd functions
   ```

2. Install the Stripe npm package (if not already installed):
   ```bash
   npm install stripe
   ```

3. Set your Stripe secret key as a Firebase config variable:
   ```bash
   firebase functions:config:set stripe.secret="sk_test_YOUR_SECRET_KEY_HERE"
   ```

4. Verify the configuration:
   ```bash
   firebase functions:config:get
   ```

---

### 4. Deploy Firebase Cloud Functions

Deploy the updated Cloud Functions:

```bash
firebase deploy --only functions
```

After deployment, you'll see the function URL in the terminal output:
```
Function URL (createPaymentIntent): https://your-project-id-asia-south1.cloudfunctions.net/createPaymentIntent
```

Copy this base URL (without the function name) and update it in `stripe_payment_service.dart` (Step 2).

---

### 5. Initialize Stripe in main.dart

Ensure Stripe is initialized when the app starts. Add this to your `main.dart`:

```dart
import 'package:pbmc/services/stripe_payment_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Stripe
  await StripePaymentService.init();

  runApp(MyApp());
}
```

---

### 6. Update Firestore Security Rules

Add these security rules to ensure only paid users can access plan files:

```javascript
match /purchased_plans/{planId} {
  allow read: if request.auth != null &&
                 request.auth.uid == resource.data.motherId &&
                 resource.data.paymentStatus == 'paid';
  allow write: if false; // Only Cloud Functions can write
}

match /doctor_earnings/{doctorId}/transactions/{transactionId} {
  allow read: if request.auth != null &&
                 request.auth.uid == doctorId;
  allow write: if false; // Only Cloud Functions can write
}
```

---

### 7. Test the Integration

#### Test Mode Testing:

1. Use Stripe test cards:
   - **Success**: `4242 4242 4242 4242`
   - **Declined**: `4000 0000 0000 0002`
   - **3D Secure**: `4000 0025 0000 3155`

2. Use any future expiry date (e.g., 12/34)
3. Use any 3-digit CVC (e.g., 123)
4. Use any valid postal code

#### Test Flow:

1. Open the app and navigate to a nutritionist's plans
2. Select a plan (should show "Locked" and "Pay Now" button)
3. Click "Pay Now"
4. Complete payment with test card
5. Verify:
   - Plan shows "Purchased" badge
   - "View Plan" button is now enabled
   - Plan appears in "Purchased Plans" screen
   - Payment recorded in Stripe Dashboard

---

### 8. Supported Currencies

By default, the system uses **PKR (Pakistani Rupee)**. To change:

1. Update in `stripe_payment_service.dart`:
```dart
currency: 'usd', // or 'eur', 'gbp', etc.
```

2. Update in `PaymentConfirmationScreen.dart` display text.

---

### 9. Production Checklist

Before going live:

- [ ] Replace test keys with live keys in `stripe_payment_service.dart`
- [ ] Update Cloud Functions config with live secret key
- [ ] Deploy Cloud Functions with live keys
- [ ] Test with real card (small amount)
- [ ] Enable Stripe webhooks for payment confirmations
- [ ] Set up email receipts in Stripe Dashboard
- [ ] Configure tax settings if required
- [ ] Enable 3D Secure for enhanced security

---

### 10. Webhook Setup (Optional but Recommended)

For production, set up webhooks to handle payment confirmations:

1. Go to **Stripe Dashboard** → **Developers** → **Webhooks**
2. Add endpoint: `https://your-project-id.cloudfunctions.net/stripeWebhook`
3. Select events:
   - `payment_intent.succeeded`
   - `payment_intent.payment_failed`
   - `charge.refunded`

4. Create a new Cloud Function to handle webhooks (example provided in documentation).

---

## Files Modified

### New Files Created:
- `lib/services/stripe_payment_service.dart` - Main payment service
- `lib/Screens/Mother side/recovery/PaymentConfirmationScreen.dart` - Payment UI

### Files Updated:
- `lib/Screens/Mother side/recovery/plan.dart` - Added payment integration
- `lib/Screens/Mother side/recovery/PurchasedPlan.dart` - Added payment verification
- `functions/index.js` - Added `createPaymentIntent` function

---

## How It Works

### For Mothers:
1. Browse available recovery plans from nutritionists
2. See plans as "Locked" with "Pay Now" button
3. Click "Pay Now" to see payment details
4. Complete secure Stripe payment
5. Plan unlocks and shows "Purchased" badge
6. Can now view and download the plan

### For Nutritionists:
- No changes needed
- Receive payment notifications
- Earnings tracked in `doctor_earnings` collection

### Payment Flow:
```
Mother selects plan
     ↓
Clicks "Pay Now"
     ↓
Payment Confirmation Screen
     ↓
Stripe Payment Sheet
     ↓
Payment Processing
     ↓
Cloud Function creates payment intent
     ↓
Stripe processes payment
     ↓
On success:
  - Save to purchased_plans (paymentStatus: 'paid')
  - Record earnings
  - Send notifications
     ↓
Plan unlocked for viewing
```

---

## Troubleshooting

### Payment Sheet Doesn't Open
- Verify publishable key is correct
- Check Cloud Functions URL is correct
- Ensure Stripe.init() is called in main.dart

### "Error creating payment intent"
- Check Cloud Functions logs: `firebase functions:log`
- Verify secret key is set: `firebase functions:config:get`
- Ensure functions are deployed: `firebase deploy --only functions`

### "This plan has not been paid for"
- Check Firestore `purchased_plans` collection
- Verify `paymentStatus` field is set to 'paid'
- Ensure `planId` matches between collections

### Payment Succeeds but Plan Still Locked
- Check network connectivity
- Refresh the plan list
- Verify Cloud Function successfully wrote to Firestore
- Check Firestore security rules

---

## Support

For Stripe-specific issues:
- [Stripe Documentation](https://stripe.com/docs)
- [Stripe Support](https://support.stripe.com/)

For Flutter Stripe issues:
- [Flutter Stripe Package](https://pub.dev/packages/flutter_stripe)
- [GitHub Issues](https://github.com/flutter-stripe/flutter_stripe/issues)

---

## Security Notes

- Never commit API keys to version control
- Always use environment variables for production
- Enable Stripe Radar for fraud detection
- Implement rate limiting on Cloud Functions
- Regularly review Stripe Dashboard for suspicious activity
- Keep flutter_stripe package updated

---

## Cost Estimation

Stripe charges:
- **2.9% + PKR 5** per successful card charge (Pakistan)
- No setup fees
- No monthly fees
- Rates vary by country

Firebase costs:
- Cloud Functions: First 2M invocations/month free
- Firestore: First 50K reads/day free

---

## Next Steps

1. Complete all setup steps above
2. Test thoroughly in test mode
3. Review security rules
4. Set up webhooks for production
5. Switch to live keys when ready
6. Monitor Stripe Dashboard regularly

---

**Setup Complete!** 🎉

Your PBMC app now has secure Stripe payment integration. Users must pay before viewing diet plans, and all payments are tracked securely.
