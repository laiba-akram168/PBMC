# PBMC Project Tasks

## ✅ Completed Tasks

### Stripe Payment Integration for Marketplace
- [x] Implement Stripe payment processing in Marketplace.dart
- [x] Add Firebase function for creating payment intents
- [x] Initialize Stripe in main.dart
- [x] Handle payment success/failure scenarios
- [x] Save order details to Firestore after successful payment
- [x] Test payment flow end-to-end
- [x] App compiles and runs successfully with Stripe integration

## 🔄 In Progress Tasks

### Notification Fix Implementation

#### Goal: Fix notification issue when mother requests therapy - notifications should pop up on both doctor and mother sides

#### Steps to Complete:
1. [ ] Update TherapyRequest.dart to send direct push notifications to doctor
2. [ ] Add local notification confirmation for mother after request submission
3. [ ] Update local_notify.dart to ensure proper initialization
4. [ ] Test notification functionality
5. [ ] Verify both sides receive notifications

#### Current Status:
- Analysis complete: Notification system only creates Firestore documents but doesn't send actual push notifications
- Plan created: Need to implement direct FCM sending and local notifications

#### Testing Checklist:
- [ ] Mother submits therapy request → Doctor receives push notification
- [ ] Mother receives local confirmation notification
- [ ] Error handling works for missing FCM tokens
- [ ] Notifications appear on both Android and iOS

#### Files to Modify:
- lib/Screens/Mother side/Therapy/TherapyRequest.dart
- lib/core/local_notify.dart

#### Dependencies:
- firebase_messaging: ^14.7.11
- flutter_local_notifications: ^16.3.0
