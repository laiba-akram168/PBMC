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

// Configure Nodemailer (use environment variables for credentials in production)
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: 'your_gmail_address@gmail.com', // replace with your email
    pass: 'your_gmail_app_password',      // replace with your app password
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
      res.status(500).send({ success: false, error: err.message });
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
// 6. Create Stripe Payment Intent for Marketplace
// ============================================================
exports.createPaymentIntent = functions
  .region('asia-south1')
  .https.onRequest(async (req, res) => {
    if (req.method !== 'POST') {
      return res.status(405).send('Method Not Allowed');
    }

    const { amount, currency = 'pkr', userId } = req.body;

    if (!amount || !userId) {
      return res.status(400).send('Missing amount or userId');
    }

    try {
      const paymentIntent = await stripe.paymentIntents.create({
        amount: Math.round(amount * 100), // Convert to cents (or paisa for PKR)
        currency: currency.toLowerCase(),
        metadata: { userId },
      });

      res.status(200).send({
        clientSecret: paymentIntent.client_secret,
      });
    } catch (error) {
      console.error('Error creating payment intent:', error);
      res.status(500).send({ error: error.message });
    }
  });
