const functions = require("firebase-functions");
const admin = require("firebase-admin");

// Initialize Admin SDK once
try { admin.app(); } catch { admin.initializeApp(); }

// Helper: send to one token
async function sendToToken({ token, title, body, data = {} }) {
  if (!token) return;
  const message = {
    token,
    notification: { title, body },
    data: { click_action: "FLUTTER_NOTIFICATION_CLICK", ...data },
  };
  return admin.messaging().send(message);
}

// Helper: send to many tokens
async function sendToMany(tokens = [], { title, body, data = {} }) {
  const cleaned = tokens.filter(Boolean);
  if (cleaned.length === 0) return { successCount: 0, failureCount: 0 };
  const message = {
    tokens: cleaned,
    notification: { title, body },
    data: { click_action: "FLUTTER_NOTIFICATION_CLICK", ...data },
  };
  return admin.messaging().sendMulticast(message);
}

// 1. On therapy request creation: notify both mother and doctor
exports.onTherapyRequestCreate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onCreate(async (snap, context) => {
    const data = snap.data() || {};
    const doctorId = data.doctorId;
    const motherId = data.motherId;
    if (!doctorId || !motherId) return;

    const doctorDoc = await admin.firestore().collection("Doctors").doc(doctorId).get();
    const motherDoc = await admin.firestore().collection("users").doc(motherId).get();
    const doctorToken = doctorDoc.get("fcmToken");
    const motherToken = motherDoc.get("fcmToken");
    console.log('Doctor Token:', doctorToken);
    console.log('Mother Token:', motherToken);
    const sendResult = await sendToMany([doctorToken, motherToken], {
      title: "New Therapy Request",
      body: "A new therapy session has been requested.",
      data: { type: "therapy_request", requestId: context.params.requestId },
    });
    console.log('Send Result:', sendResult);
  });

// 2. On therapy request update (accepted): notify both mother and doctor
exports.onTherapyRequestUpdate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};
    if (before.status === after.status) return;
    const doctorId = after.doctorId;
    const motherId = after.motherId;
    if (!doctorId || !motherId) return;

    const doctorDoc = await admin.firestore().collection("Doctors").doc(doctorId).get();
    const motherDoc = await admin.firestore().collection("users").doc(motherId).get();
    const doctorToken = doctorDoc.get("fcmToken");
    const motherToken = motherDoc.get("fcmToken");

    let title = "Therapy Request Updated";
    let body = "Your therapy request has been updated.";
    if (after.status === "accepted") {
      title = "Request Accepted";
      body = "Your therapist accepted the request. Please proceed to payment/confirmation.";
    } else if (after.status === "rejected") {
      title = "Request Rejected";
      body = "Sorry, your therapy request was rejected.";
    }

    await sendToMany([doctorToken, motherToken], {
      title,
      body,
      data: { type: "therapy_request_status", requestId: context.params.requestId, status: after.status || "" },
    });
  });

// 3. On payment: notify both mother and doctor
exports.onTherapyPaymentUpdate = functions
  .region("asia-south1")
  .firestore.document("therapy_requests/{requestId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};
    if (before.paymentStatus === after.paymentStatus) return;
    if (after.paymentStatus !== "paid") return;
    const doctorId = after.doctorId;
    const motherId = after.motherId;
    if (!doctorId || !motherId) return;

    const doctorDoc = await admin.firestore().collection("users").doc(doctorId).get();
    const motherDoc = await admin.firestore().collection("users").doc(motherId).get();
    const doctorToken = doctorDoc.get("fcmToken");
    const motherToken = motherDoc.get("fcmToken");

    await sendToMany([doctorToken, motherToken], {
      title: "Payment Received",
      body: "Payment for the therapy session has been completed.",
      data: { type: "therapy_payment", requestId: context.params.requestId },
    });
  });

// 4. On prescription upload: notify doctor
exports.onPrescriptionUpload = functions
  .region("asia-south1")
  .firestore.document("session_history/{sessionId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};
    if (before.prescriptionUrl === after.prescriptionUrl && before.notes === after.notes) return;
    const doctorId = after.doctorId;
    if (!doctorId) return;
    const doctorDoc = await admin.firestore().collection("users").doc(doctorId).get();
    const doctorToken = doctorDoc.get("fcmToken");
    await sendToToken({
      token: doctorToken,
      title: "Prescription Uploaded",
      body: "Prescription and notes have been uploaded for the session.",
      data: { type: "prescription_upload", sessionId: context.params.sessionId },
    });
  });

// HTTPS endpoint for sending FCM v1 notifications from Flutter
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
    } catch (error) {
      res.status(500).send({ success: false, error: error.message });
    }
  });


  /**
   * Node.js (Firebase Functions v2 or v1 compatible) minimal FCM v1 sender.
   * Deploy as an HTTPS function named "sendFcmMessage".
   */
  const functions = require('firebase-functions');
  const admin = require('firebase-admin');
  if (!admin.apps.length) admin.initializeApp();

  exports.sendFcmMessage = functions.https.onRequest(async (req, res) => {
    try {
      const { token, title, body, data } = req.body || {};
      if (!token) return res.status(400).send('token is required');
      const message = {
        token,
        notification: { title: title || 'PBMC', body: body || '' },
        data: Object.assign({}, data),
        android: { priority: 'high' },
        apns: { headers: { 'apns-priority': '10' } },
      };
      const id = await admin.messaging().send(message);
      res.status(200).json({ messageId: id });
    } catch (e) {
      console.error(e);
      res.status(500).send(String(e));
    }
  });
