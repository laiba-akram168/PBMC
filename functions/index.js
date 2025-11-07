const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require('nodemailer');
const stripe = require('stripe')(functions.config().stripe.secret);

// Initialize Admin SDK once
try {
  admin.app();
} catch {
  admin.initializeApp();
}

// Configure Nodemailer with environment variables
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: process.env.GMAIL_USER,
    pass: process.env.GMAIL_PASS
  },
});

// ------------------------------
// Helper: send to one token
// ------------------------------
async function sendToToken({ token, title, body, data = {} }) {
  if (!token) return;
  const message = {
    token,
    notification: { title, body },
    data: { click_action: "FLUTTER_NOTIFICATION_CLICK", ...data },
  };
  return admin.messaging().send(message);
}

// ------------------------------
// Helper: send to many tokens
// ------------------------------
async function sendToMany(tokens = [], { title, body, data = {} }) {
  const cleaned = tokens.filter(Boolean);
  if (cleaned.length === 0)
    return { successCount: 0, failureCount: 0 };

  const message = {
    tokens: cleaned,
    notification: { title, body },
    data: { click_action: "FLUTTER_NOTIFICATION_CLICK", ...data },
  };
  return admin.messaging().sendMulticast(message);
}

// Import doctor approval function
const doctorApproval = require('./doctor-approval');

// Export all functions
exports.onDoctorVerificationUpdate = doctorApproval.onDoctorVerificationUpdate;

// ------------------------------
// Helper: fetch token from users or Doctors
// ------------------------------
async function getUserToken(uid) {
  if (!uid) return null;

  // Try users collection
  let doc = await admin.firestore().collection("users").doc(uid).get();
  if (doc.exists && doc.get("fcmToken")) return doc.get("fcmToken");

  // Try Doctors collection
  doc = await admin.firestore().collection("Doctors").doc(uid).get();
  if (doc.exists && doc.get("fcmToken")) return doc.get("fcmToken");

  return null;
}

// Helper to send session confirmation email
async function sendSessionEmail({ to, subject, text }) {
  const mailOptions = {
    from: 'PBMC <your_gmail_address@gmail.com>',
    to,
    subject,
    text,
  };
  return transporter.sendMail(mailOptions);
}

// ============================================================
// 1. On therapy request creation → notify doctor + mother
// ============================================================
exports.onTherapyRequestCreate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onCreate(async (snap, context) => {
    console.log("=== onTherapyRequestCreate Triggered ===");
    const data = snap.data() || {};
    const { doctorId, motherId } = data;

    if (!doctorId || !motherId) {
      console.log("❌ Missing doctorId or motherId");
      return;
    }

    try {
      const doctorToken = await getUserToken(doctorId);
      const motherToken = await getUserToken(motherId);

      console.log("Doctor Token:", doctorToken);
      console.log("Mother Token:", motherToken);

      const tokens = [doctorToken, motherToken].filter(Boolean);
      if (tokens.length === 0) {
        console.log("❌ No valid FCM tokens found");
        return;
      }

      const result = await sendToMany(tokens, {
        title: "New Therapy Request",
        body: "A new therapy session has been requested.",
        data: { type: "therapy_request", requestId: context.params.requestId },
      });

      console.log("FCM Result:", JSON.stringify(result, null, 2));
    } catch (err) {
      console.error("Error in onTherapyRequestCreate:", err);
    }
  });

// ============================================================
// 2. On therapy request status update → notify doctor + mother
// ============================================================
exports.onTherapyRequestUpdate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};

    if (before.status === after.status) return;

    const { doctorId, motherId } = after;
    if (!doctorId || !motherId) return;

    const doctorToken = await getUserToken(doctorId);
    const motherToken = await getUserToken(motherId);

    let title = "Therapy Request Updated";
    let body = "Your therapy request has been updated.";

    if (after.status === "accepted") {
      title = "Request Accepted";
      body =
        "Your therapist accepted the request. Please proceed to payment/confirmation.";
    } else if (after.status === "rejected") {
      title = "Request Rejected";
      body = "Sorry, your therapy request was rejected.";
    }

    await sendToMany([doctorToken, motherToken], {
      title,
      body,
      data: {
        type: "therapy_request_status",
        requestId: context.params.requestId,
        status: after.status || "",
      },
    });
  });

// ============================================================
// 3. On therapy payment → notify doctor + mother
// ============================================================
exports.onTherapyPaymentUpdate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};

    if (before.paymentStatus === after.paymentStatus) return;
    if (after.paymentStatus !== "paid") return;

    const { doctorId, motherId } = after;
    if (!doctorId || !motherId) return;

    const doctorToken = await getUserToken(doctorId);
    const motherToken = await getUserToken(motherId);

    await sendToMany([doctorToken, motherToken], {
      title: "Payment Received",
      body: "Payment for the therapy session has been completed.",
      data: { type: "therapy_payment", requestId: context.params.requestId },
    });
  });

// ============================================================
// 4. On prescription upload → notify doctor
// ============================================================
exports.onPrescriptionUpload = functions
  .region("asia-south1")
  .firestore.document("session_history/{sessionId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};

    if (
      before.prescriptionUrl === after.prescriptionUrl &&
      before.notes === after.notes
    )
      return;

    const { doctorId } = after;
    if (!doctorId) return;

    const doctorToken = await getUserToken(doctorId);

    await sendToToken({
      token: doctorToken,
      title: "Prescription Uploaded",
      body: "Prescription and notes have been uploaded for the session.",
      data: {
        type: "prescription_upload",
        sessionId: context.params.sessionId,
      },
    });
  });

// ============================================================
// 5. HTTPS endpoint → manual push from Flutter
// ============================================================
exports.sendFcmMessage = functions
  .region("asia-south1")
  .https.onRequest(async (req, res) => {
    // Add CORS headers
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
    res.set('Access-Control-Allow-Headers', 'Content-Type');

    // Handle preflight
    if (req.method === 'OPTIONS') {
      return res.status(204).send('');
    }

    if (req.method !== "POST") {
      return res.status(405).send("Method Not Allowed");
    }
    const { token, title, body, data } = req.body;
    if (!token || !title || !body) {
      return res.status(400).send("Missing required fields");
    }
    try {
      const result = await sendToToken({ token, title, body, data });
      res.status(200).send({ success: true, result });
    } catch (err) {
      console.error("Error in sendFcmMessage:", err);
      res.status(500).send({ success: false, error: err.message });
    }
  });

// ============================================================
// 6. Firestore Trigger → Auto-send queued notifications
// ============================================================
exports.sendQueuedNotification = functions
  .region("asia-south1")
  .firestore.document("fcm_notifications/{notificationId}")
  .onCreate(async (snap, context) => {
    console.log("=== sendQueuedNotification Triggered ===");
    const notification = snap.data() || {};

    // Skip if already processed
    if (notification.status !== "pending") {
      console.log("Skipping non-pending notification:", context.params.notificationId);
      return null;
    }

    const { fcmToken, notification: notifData, data, priority } = notification;

    if (!fcmToken) {
      console.error("No FCM token provided");
      await snap.ref.update({ status: "failed", error: "No FCM token" });
      return null;
    }

    // Construct FCM message
    const message = {
      token: fcmToken,
      notification: {
        title: notifData?.title || "Notification",
        body: notifData?.body || "",
      },
      data: data || {},
      android: {
        priority: priority || "high",
        notification: {
          sound: "default",
          clickAction: "FLUTTER_NOTIFICATION_CLICK",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      // Send FCM message
      const response = await admin.messaging().send(message);
      console.log("✅ Successfully sent notification:", response);

      // Update status to sent
      await snap.ref.update({
        status: "sent",
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
        response: response,
      });

      return response;
    } catch (error) {
      console.error("❌ Error sending notification:", error);

      // Update status to failed with retry logic
      const attempts = (notification.attempts || 0) + 1;
      const updateData = {
        status: attempts < 3 ? "pending" : "failed",
        attempts: attempts,
        lastError: error.message,
        lastAttemptAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      await snap.ref.update(updateData);

      return null;
    }
  });

// HTTPS function to send session confirmation email to both users
exports.sendSessionConfirmationEmail = functions
  .region('asia-south1')
  .https.onRequest(async (req, res) => {
    const { requestId } = req.body;
    if (!requestId) return res.status(400).send('Missing requestId');
    try {
      const requestSnap = await admin.firestore().collection('therapy_requests').doc(requestId).get();
      if (!requestSnap.exists) return res.status(404).send('Request not found');
      const request = requestSnap.data();
      const doctorSnap = await admin.firestore().collection('Doctors').doc(request.doctorId).get();
      const motherSnap = await admin.firestore().collection('users').doc(request.motherId).get();
      const doctorEmail = doctorSnap.get('email');
      const motherEmail = motherSnap.get('email');
      if (!doctorEmail || !motherEmail) return res.status(400).send('Missing user emails');
      const sessionDetails = `Session Confirmed!\nDoctor: ${doctorSnap.get('name') || ''}\nMother: ${motherSnap.get('displayName') || ''}\nDate/Slot: ${request.slotLabel}\nMethod: ${request.method}\nFee: Rs ${request.fee}`;
      await sendSessionEmail({
        to: doctorEmail,
        subject: 'Upcoming Appointment Confirmed',
        text: `Your upcoming appointment is confirmed.\n${sessionDetails}`,
      });
      await sendSessionEmail({
        to: motherEmail,
        subject: 'Upcoming Appointment Confirmed',
        text: `Your upcoming appointment is confirmed.\n${sessionDetails}`,
      });
      return res.status(200).send('Emails sent');
    } catch (e) {
      console.error('Error sending session confirmation emails:', e);
      return res.status(500).send('Internal error');
    }
  });

// ============================================================
// 7. Create Stripe Payment Intent for Recovery Plans
// ============================================================
exports.createPaymentIntent = functions
  .region('asia-south1')
  .https.onRequest(async (req, res) => {
    // Add CORS headers
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
    res.set('Access-Control-Allow-Headers', 'Content-Type');

    // Handle preflight
    if (req.method === 'OPTIONS') {
      return res.status(204).send('');
    }

    if (req.method !== 'POST') {
      return res.status(405).send('Method Not Allowed');
    }

    const {
      amount,
      currency = 'pkr',
      motherId,
      planId,
      nutritionistId
    } = req.body;

    if (!amount || !motherId) {
      return res.status(400).send('Missing required fields');
    }

    try {
      console.log('Creating payment intent for:', { amount, currency, motherId, planId });

      // Get or create Stripe customer
      let customerId;
      const userDoc = await admin.firestore().collection('users').doc(motherId).get();

      if (userDoc.exists && userDoc.get('stripeCustomerId')) {
        customerId = userDoc.get('stripeCustomerId');
      } else {
        // Create new Stripe customer
        const customer = await stripe.customers.create({
          metadata: {
            firebaseUID: motherId,
          },
        });
        customerId = customer.id;

        // Save customer ID to Firestore
        await admin.firestore().collection('users').doc(motherId).update({
          stripeCustomerId: customerId,
        });
      }

      // Create ephemeral key for the customer
      const ephemeralKey = await stripe.ephemeralKeys.create(
        { customer: customerId },
        { apiVersion: '2024-12-18.acacia' }
      );

      // Create payment intent
      const paymentIntent = await stripe.paymentIntents.create({
        amount: amount, // Amount in cents (already converted in Flutter)
        currency: currency.toLowerCase(),
        customer: customerId,
        automatic_payment_methods: {
          enabled: true,
        },
        metadata: {
          motherId,
          planId: planId || '',
          nutritionistId: nutritionistId || '',
        },
      });

      res.status(200).send({
        paymentIntentId: paymentIntent.id,
        clientSecret: paymentIntent.client_secret,
        customer: customerId,
        ephemeralKey: ephemeralKey.secret,
      });
    } catch (error) {
      console.error('Error creating payment intent:', error);
      res.status(500).send({ error: error.message });
    }
  });
