const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require('nodemailer');
const stripe = require('stripe')(functions.config().stripe.secret);
const twilio = require('twilio');

// Import marketplace functions
const marketplaceOrders = require('./marketplace-orders');

// Import caretaker approval functions
const caretakerApproval = require('./caretaker-approval');


try {
  admin.app();
} catch {
  admin.initializeApp();
}

let transporter;
try {
  const emailUser = functions.config().email?.user || process.env.EMAIL_USER;
  const emailPass = functions.config().email?.pass || process.env.EMAIL_PASS;
  
  if (emailUser && emailPass) {
    transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: emailUser,
        pass: emailPass,
      },
    });
    console.log('✅ Email transporter configured successfully');
  } else {
    console.warn('⚠️ Email credentials not configured. Verification emails will not be sent.');
  }
} catch (error) {
  console.error('❌ Error configuring email transporter:', error.message);
}

let twilioClient;
try {
  const twilioAccountSid = functions.config().twilio?.account_sid;
  const twilioAuthToken = functions.config().twilio?.auth_token;
  if (twilioAccountSid && twilioAuthToken) {
    twilioClient = twilio(twilioAccountSid, twilioAuthToken);
  }
} catch (error) {
  console.log('Twilio not configured:', error.message);
}


exports.sendDoctorVerificationEmail = functions.firestore
  .document('Doctors/{doctorId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    if (before.approvalStatus !== 'approved' && after.approvalStatus === 'approved') {
      try {
        if (!transporter) {
          console.error('❌ Email transporter not configured. Cannot send verification email.');
          return null;
        }

        const doctorId = context.params.doctorId;
        
        const actionCodeSettings = {
          url: `https://pbmc-fd391.web.app/verify-email?uid=${doctorId}`,
          handleCodeInApp: true,
        };
        
        const userRecord = await admin.auth().getUser(doctorId);
        const verificationLink = await admin.auth().generateEmailVerificationLink(
          userRecord.email,
          actionCodeSettings
        );
        
        const emailUser = functions.config().email?.user || process.env.EMAIL_USER || 'noreply@pbmc.com';
        
        const mailOptions = {
          from: `PBMC Admin <${emailUser}>`,
          to: after.email,
          subject: '🎉 Your Doctor Application Has Been Approved!',
          html: `
            <!DOCTYPE html>
            <html>
            <head>
              <style>
                body {
                  font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                  background-color: #f4f4f4;
                  margin: 0;
                  padding: 20px;
                }
                .container {
                  max-width: 600px;
                  margin: 0 auto;
                  background: white;
                  border-radius: 16px;
                  overflow: hidden;
                  box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
                }
                .header {
                  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                  color: white;
                  padding: 40px 30px;
                  text-align: center;
                }
                .header h1 {
                  margin: 0;
                  font-size: 28px;
                }
                .content {
                  padding: 40px 30px;
                }
                .content h2 {
                  color: #333;
                  margin-bottom: 20px;
                }
                .content p {
                  color: #666;
                  line-height: 1.6;
                  margin-bottom: 15px;
                }
                .info-box {
                  background: #f8f9ff;
                  border-left: 4px solid #667eea;
                  padding: 15px;
                  margin: 20px 0;
                }
                .info-box strong {
                  color: #667eea;
                }
                .button {
                  display: inline-block;
                  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                  color: white;
                  text-decoration: none;
                  padding: 15px 40px;
                  border-radius: 30px;
                  font-weight: bold;
                  margin: 20px 0;
                  text-align: center;
                }
                .footer {
                  background: #f8f9fa;
                  padding: 20px 30px;
                  text-align: center;
                  color: #999;
                  font-size: 14px;
                }
              </style>
            </head>
            <body>
              <div class="container">
                <div class="header">
                  <h1>🩺 PBMC - Postpartum Care</h1>
                </div>
                <div class="content">
                  <h2>Congratulations, Dr. ${after.name}! 🎉</h2>
                  <p>We're thrilled to inform you that your application to join PBMC as a <strong>${after.specialty}</strong> has been <strong>approved</strong>!</p>
                  
                  <div class="info-box">
                    <p><strong>Next Step:</strong> Verify your email address to activate your account.</p>
                  </div>
                  
                  <p>Please click the button below to verify your email address and complete your registration:</p>
                  
                  <div style="text-align: center;">
                    <a href="${verificationLink}" class="button">Verify Email Address</a>
                  </div>
                  
                  <p style="margin-top: 30px;">After verification, you can:</p>
                  <ul>
                    <li>✅ Login to your doctor account</li>
                    <li>✅ Access your dashboard</li>
                    <li>✅ Start consulting with patients</li>
                    <li>✅ Manage your profile and appointments</li>
                  </ul>
                  
                  <p style="margin-top: 30px; font-size: 14px; color: #999;">
                    <strong>Note:</strong> This verification link will expire in 24 hours. If you didn't request this, please contact our support team.
                  </p>
                </div>
                <div class="footer">
                  <p>© 2025 PBMC - Post Birth Mother Care. All rights reserved.</p>
                  <p>Need help? Contact us at support@pbmc.com</p>
                </div>
              </div>
            </body>
            </html>
          `,
        };
        
        await transporter.sendMail(mailOptions);
        console.log(`✅ Verification email sent successfully to ${after.email}`);
        
        await admin.firestore().collection('Doctors').doc(doctorId).update({
          verificationEmailSent: true,
          verificationEmailSentAt: admin.firestore.FieldValue.serverTimestamp()
        });
        
        return null;
      } catch (error) {
        console.error('❌ Error sending verification email:', error);
        
        await admin.firestore().collection('Doctors').doc(context.params.doctorId).update({
          verificationEmailError: error.message,
          verificationEmailSent: false
        });
        
        return null;
      }
    }
    
    return null;
  });


async function sendToToken({ token, title, body, data = {} }) {
  if (!token) return;
  const message = {
    token,
    notification: { title, body },
    data: { click_action: "FLUTTER_NOTIFICATION_CLICK", ...data },
  };
  return admin.messaging().send(message);
}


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


async function getUserToken(uid) {
  if (!uid) return null;

  let doc = await admin.firestore().collection("users").doc(uid).get();
  if (doc.exists && doc.get("fcmToken")) return doc.get("fcmToken");

  doc = await admin.firestore().collection("Doctors").doc(uid).get();
  if (doc.exists && doc.get("fcmToken")) return doc.get("fcmToken");

  return null;
}


async function sendSessionEmail({ to, subject, text }) {
  const mailOptions = {
    from: 'PBMC <your_gmail_address@gmail.com>',
    to,
    subject,
    text,
  };
  return transporter.sendMail(mailOptions);
}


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

// ------------------------------
// Cloud Function: Send New Order Notifications
// Triggers when a new order is created
// ------------------------------
exports.sendNewOrderNotifications = functions.firestore
  .document('Orders/{orderId}')
  .onCreate(async (snapshot, context) => {
    const orderId = context.params.orderId;
    const order = snapshot.data();
    
    try {
      console.log(`New order ${orderId} created, sending notifications...`);
      
      // Send Email
      await sendNewOrderEmail(order, orderId);
      
      // Send SMS if phone number exists and Twilio is configured
      if (order.customerPhone && twilioClient) {
        await sendNewOrderSMS(order, orderId);
      }
      
      // Send WhatsApp if phone number exists and Twilio is configured
      if (order.customerPhone && twilioClient) {
        await sendNewOrderWhatsApp(order, orderId);
      }
      
      console.log(`New order notifications sent successfully for order ${orderId}`);
    } catch (error) {
      console.error(`Error sending new order notifications for ${orderId}:`, error);
      // Don't throw error to avoid function retry
    }
  });

// Helper function to send new order email
async function sendNewOrderEmail(order, orderId) {
  const customerName = order.shippingAddress?.fullName || order.customer || 'Valued Customer';
  const customerEmail = order.customerEmail;
  
  if (!customerEmail) {
    console.log('No email address for order', orderId);
    return;
  }
  
  const productsHtml = order.products.map(item => `
    <tr>
      <td style="padding: 10px; border-bottom: 1px solid #eee;">${item.productName}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: center;">${item.quantity}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.price.toFixed(0)}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.total.toFixed(0)}</td>
    </tr>
  `).join('');
  
  const mailOptions = {
    from: 'PBMC Marketplace <your_gmail_address@gmail.com>',
    to: customerEmail,
    subject: `Order Received - ${order.orderId}`,
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <style>
          body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
          .container { max-width: 600px; margin: 0 auto; padding: 20px; }
          .header { background: linear-gradient(135deg, #5E3A6E 0%, #3A1C4A 100%); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
          .content { background: #f9f9f9; padding: 30px; border-radius: 0 0 10px 10px; }
          .order-details { background: white; padding: 20px; border-radius: 8px; margin: 20px 0; }
          .status-badge { display: inline-block; padding: 8px 16px; background: #FF9800; color: white; border-radius: 20px; font-weight: bold; }
          table { width: 100%; border-collapse: collapse; margin: 20px 0; }
          .total-row { font-weight: bold; background: #f5f5f5; }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h1>✅ Order Received!</h1>
          </div>
          <div class="content">
            <p>Dear ${customerName},</p>
            <p>Thank you for your order! We've received it and will process it shortly.</p>
            
            <div class="order-details">
              <h2>Order Details</h2>
              <p><strong>Order ID:</strong> ${order.orderId}</p>
              <p><strong>Status:</strong> <span class="status-badge">PENDING</span></p>
              
              <h3>Items Ordered</h3>
              <table>
                <thead>
                  <tr style="background: #5E3A6E; color: white;">
                    <th style="padding: 10px; text-align: left;">Product</th>
                    <th style="padding: 10px; text-align: center;">Qty</th>
                    <th style="padding: 10px; text-align: right;">Price</th>
                    <th style="padding: 10px; text-align: right;">Total</th>
                  </tr>
                </thead>
                <tbody>
                  ${productsHtml}
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Subtotal:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.subtotal.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Tax:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.tax.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Shipping:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.shippingCost.toFixed(0)}</td>
                  </tr>
                  <tr class="total-row">
                    <td colspan="3" style="padding: 10px; text-align: right; font-size: 18px;"><strong>Total:</strong></td>
                    <td style="padding: 10px; text-align: right; font-size: 18px; color: #5E3A6E;">PKR ${order.total.toFixed(0)}</td>
                  </tr>
                </tbody>
              </table>
              
              <h3>Shipping Address</h3>
              <p>
                ${order.shippingAddress.fullName}<br>
                ${order.shippingAddress.phone}<br>
                ${order.shippingAddress.addressLine1}<br>
                ${order.shippingAddress.addressLine2 ? order.shippingAddress.addressLine2 + '<br>' : ''}
                ${order.shippingAddress.city}, ${order.shippingAddress.state} ${order.shippingAddress.postalCode}<br>
                ${order.shippingAddress.country}
              </p>
              
              <h3>Payment Method</h3>
              <p>${order.paymentMethod || 'Cash on Delivery'}</p>
            </div>
            
            <p>We'll notify you once your order is confirmed and ready for shipment. You can track your order status in the app.</p>
            
            <p>Thank you for shopping with PBMC Marketplace!</p>
            
            <p style="margin-top: 30px; color: #666; font-size: 12px;">
              If you have any questions, please contact our support team.<br>
              This is an automated message, please do not reply to this email.
            </p>
          </div>
        </div>
      </body>
      </html>
    `
  };
  
  await transporter.sendMail(mailOptions);
  console.log(`New order email sent to ${customerEmail}`);
}

// Helper function to send new order SMS
async function sendNewOrderSMS(order, orderId) {
  const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
  
  if (!phoneNumber) {
    console.log('No phone number for order', orderId);
    return;
  }
  
  // Format phone number (should be in E.164 format: +country_code + number)
  const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
  
  const twilioPhoneNumber = functions.config().twilio?.phone_number;
  
  if (!twilioPhoneNumber) {
    console.log('Twilio phone number not configured');
    return;
  }
  
  const message = `✅ Order Received!\n\nOrder ID: ${order.orderId}\nTotal: PKR ${order.total.toFixed(0)}\n\nYour order is being processed. We'll notify you once it's confirmed.\n\nThank you for shopping with PBMC!`;
  
  await twilioClient.messages.create({
    body: message,
    from: twilioPhoneNumber,
    to: formattedPhone
  });
  
  console.log(`New order SMS sent to ${formattedPhone}`);
}

// Helper function to send new order WhatsApp
async function sendNewOrderWhatsApp(order, orderId) {
  const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
  
  if (!phoneNumber) {
    console.log('No phone number for order', orderId);
    return;
  }
  
  // Format phone number for WhatsApp (should be in E.164 format with whatsapp: prefix)
  const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
  const whatsappNumber = `whatsapp:${formattedPhone}`;
  
  const twilioWhatsAppNumber = functions.config().twilio?.whatsapp_number;
  
  if (!twilioWhatsAppNumber) {
    console.log('Twilio WhatsApp number not configured');
    return;
  }
  
  const productsText = order.products.map(item => 
    `• ${item.productName} x${item.quantity} - PKR ${item.total.toFixed(0)}`
  ).join('\n');
  
  const message = `✅ *Order Received!*\n\n*Order ID:* ${order.orderId}\n*Status:* ⏳ PENDING\n\n*Items:*\n${productsText}\n\n*Subtotal:* PKR ${order.subtotal.toFixed(0)}\n*Tax:* PKR ${order.tax.toFixed(0)}\n*Shipping:* PKR ${order.shippingCost.toFixed(0)}\n*Total:* PKR ${order.total.toFixed(0)}\n\n*Shipping Address:*\n${order.shippingAddress.fullName}\n${order.shippingAddress.addressLine1}\n${order.shippingAddress.city}, ${order.shippingAddress.state}\n\n*Payment:* ${order.paymentMethod || 'Cash on Delivery'}\n\nYour order is being processed. We'll notify you once it's confirmed and ready for shipment.\n\nThank you for shopping with PBMC Marketplace! 🛍️`;
  
  await twilioClient.messages.create({
    body: message,
    from: twilioWhatsAppNumber,
    to: whatsappNumber
  });
  
  console.log(`New order WhatsApp sent to ${whatsappNumber}`);
}

// ------------------------------
// Cloud Function: Send Order Confirmation Notifications
// Triggers when order status changes to 'confirmed'
// ------------------------------
exports.sendOrderConfirmationNotifications = functions.firestore
  .document('Orders/{orderId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    // Check if order status changed to 'confirmed'
    if (before.status !== 'confirmed' && after.status === 'confirmed') {
      const orderId = context.params.orderId;
      const order = after;
      
      try {
        console.log(`Order ${orderId} confirmed, sending notifications...`);
        
        // Send Email
        await sendOrderConfirmationEmail(order, orderId);
        
        // Send SMS if phone number exists and Twilio is configured
        if (order.customerPhone && twilioClient) {
          await sendOrderConfirmationSMS(order, orderId);
        }
        
        // Send WhatsApp if phone number exists and Twilio is configured
        if (order.customerPhone && twilioClient) {
          await sendOrderConfirmationWhatsApp(order, orderId);
        }
        
        console.log(`Notifications sent successfully for order ${orderId}`);
      } catch (error) {
        console.error(`Error sending notifications for order ${orderId}:`, error);
        // Don't throw error to avoid function retry
      }
    }
  });

// Helper function to send order confirmation email
async function sendOrderConfirmationEmail(order, orderId) {
  const customerName = order.shippingAddress?.fullName || order.customer || 'Valued Customer';
  const customerEmail = order.customerEmail;
  
  if (!customerEmail) {
    console.log('No email address for order', orderId);
    return;
  }
  
  const productsHtml = order.products.map(item => `
    <tr>
      <td style="padding: 10px; border-bottom: 1px solid #eee;">${item.productName}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: center;">${item.quantity}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.price.toFixed(0)}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.total.toFixed(0)}</td>
    </tr>
  `).join('');
  
  const mailOptions = {
    from: 'PBMC Marketplace <your_gmail_address@gmail.com>',
    to: customerEmail,
    subject: `Order Confirmed - ${order.orderId}`,
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <style>
          body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
          .container { max-width: 600px; margin: 0 auto; padding: 20px; }
          .header { background: linear-gradient(135deg, #5E3A6E 0%, #3A1C4A 100%); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
          .content { background: #f9f9f9; padding: 30px; border-radius: 0 0 10px 10px; }
          .order-details { background: white; padding: 20px; border-radius: 8px; margin: 20px 0; }
          .status-badge { display: inline-block; padding: 8px 16px; background: #4CAF50; color: white; border-radius: 20px; font-weight: bold; }
          table { width: 100%; border-collapse: collapse; margin: 20px 0; }
          .total-row { font-weight: bold; background: #f5f5f5; }
          .button { display: inline-block; padding: 12px 30px; background: #5E3A6E; color: white; text-decoration: none; border-radius: 5px; margin: 20px 0; }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h1>🎉 Order Confirmed!</h1>
          </div>
          <div class="content">
            <p>Dear ${customerName},</p>
            <p>Great news! Your order has been confirmed and is being prepared for shipment.</p>
            
            <div class="order-details">
              <h2>Order Details</h2>
              <p><strong>Order ID:</strong> ${order.orderId}</p>
              <p><strong>Status:</strong> <span class="status-badge">CONFIRMED</span></p>
              ${order.trackingNumber ? `<p><strong>Tracking Number:</strong> ${order.trackingNumber}</p>` : ''}
              
              <h3>Items Ordered</h3>
              <table>
                <thead>
                  <tr style="background: #5E3A6E; color: white;">
                    <th style="padding: 10px; text-align: left;">Product</th>
                    <th style="padding: 10px; text-align: center;">Qty</th>
                    <th style="padding: 10px; text-align: right;">Price</th>
                    <th style="padding: 10px; text-align: right;">Total</th>
                  </tr>
                </thead>
                <tbody>
                  ${productsHtml}
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Subtotal:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.subtotal.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Tax:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.tax.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Shipping:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${order.shippingCost.toFixed(0)}</td>
                  </tr>
                  <tr class="total-row">
                    <td colspan="3" style="padding: 10px; text-align: right; font-size: 18px;"><strong>Total:</strong></td>
                    <td style="padding: 10px; text-align: right; font-size: 18px; color: #5E3A6E;">PKR ${order.total.toFixed(0)}</td>
                  </tr>
                </tbody>
              </table>
              
              <h3>Shipping Address</h3>
              <p>
                ${order.shippingAddress.fullName}<br>
                ${order.shippingAddress.phone}<br>
                ${order.shippingAddress.addressLine1}<br>
                ${order.shippingAddress.addressLine2 ? order.shippingAddress.addressLine2 + '<br>' : ''}
                ${order.shippingAddress.city}, ${order.shippingAddress.state} ${order.shippingAddress.postalCode}<br>
                ${order.shippingAddress.country}
              </p>
              
              <h3>Payment Method</h3>
              <p>${order.paymentMethod || 'Cash on Delivery'}</p>
            </div>
            
            <p>We'll notify you once your order is shipped. You can track your order status in the app.</p>
            
            <p>Thank you for shopping with PBMC Marketplace!</p>
            
            <p style="margin-top: 30px; color: #666; font-size: 12px;">
              If you have any questions, please contact our support team.<br>
              This is an automated message, please do not reply to this email.
            </p>
          </div>
        </div>
      </body>
      </html>
    `
  };
  
  await transporter.sendMail(mailOptions);
  console.log(`Order confirmation email sent to ${customerEmail}`);
}

// Helper function to send order confirmation SMS
async function sendOrderConfirmationSMS(order, orderId) {
  const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
  
  if (!phoneNumber) {
    console.log('No phone number for order', orderId);
    return;
  }
  
  // Format phone number (should be in E.164 format: +country_code + number)
  const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
  
  const twilioPhoneNumber = functions.config().twilio?.phone_number;
  
  if (!twilioPhoneNumber) {
    console.log('Twilio phone number not configured');
    return;
  }
  
  const message = `🎉 Order Confirmed!\n\nOrder ID: ${order.orderId}\nTotal: PKR ${order.total.toFixed(0)}\n\nYour order is being prepared for shipment. Track your order in the PBMC app.\n\nThank you for shopping with us!`;
  
  await twilioClient.messages.create({
    body: message,
    from: twilioPhoneNumber,
    to: formattedPhone
  });
  
  console.log(`Order confirmation SMS sent to ${formattedPhone}`);
}

// Helper function to send order confirmation WhatsApp
async function sendOrderConfirmationWhatsApp(order, orderId) {
  const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
  
  if (!phoneNumber) {
    console.log('No phone number for order', orderId);
    return;
  }
  
  // Format phone number for WhatsApp (should be in E.164 format with whatsapp: prefix)
  const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
  const whatsappNumber = `whatsapp:${formattedPhone}`;
  
  const twilioWhatsAppNumber = functions.config().twilio?.whatsapp_number;
  
  if (!twilioWhatsAppNumber) {
    console.log('Twilio WhatsApp number not configured');
    return;
  }
  
  const productsText = order.products.map(item => 
    `• ${item.productName} x${item.quantity} - PKR ${item.total.toFixed(0)}`
  ).join('\n');
  
  const message = `🎉 *Order Confirmed!*\n\n*Order ID:* ${order.orderId}\n*Status:* ✅ CONFIRMED\n\n*Items:*\n${productsText}\n\n*Subtotal:* PKR ${order.subtotal.toFixed(0)}\n*Tax:* PKR ${order.tax.toFixed(0)}\n*Shipping:* PKR ${order.shippingCost.toFixed(0)}\n*Total:* PKR ${order.total.toFixed(0)}\n\n*Shipping Address:*\n${order.shippingAddress.fullName}\n${order.shippingAddress.addressLine1}\n${order.shippingAddress.city}, ${order.shippingAddress.state}\n\n*Payment:* ${order.paymentMethod || 'Cash on Delivery'}\n\nWe'll notify you once your order is shipped. Track your order in the PBMC app.\n\nThank you for shopping with PBMC Marketplace! 🛍️`;
  
  await twilioClient.messages.create({
    body: message,
    from: twilioWhatsAppNumber,
    to: whatsappNumber
  });
  
  console.log(`Order confirmation WhatsApp sent to ${whatsappNumber}`);
}

// ------------------------------
// Cloud Function: Send Order Shipped Notifications
// ------------------------------
exports.sendOrderShippedNotifications = functions.firestore
  .document('Orders/{orderId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    // Check if order status changed to 'shipped'
    if (before.status !== 'shipped' && after.status === 'shipped') {
      const orderId = context.params.orderId;
      const order = after;
      
      try {
        console.log(`Order ${orderId} shipped, sending notifications...`);
        
        // Send SMS notification
        if (order.customerPhone && twilioClient) {
          const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
          const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
          const twilioPhoneNumber = functions.config().twilio?.phone_number;
          
          if (twilioPhoneNumber) {
            const message = `📦 Order Shipped!\n\nOrder ID: ${order.orderId}\n${order.trackingNumber ? `Tracking: ${order.trackingNumber}\n` : ''}Your order is on its way! Track it in the PBMC app.\n\nPBMC Marketplace`;
            
            await twilioClient.messages.create({
              body: message,
              from: twilioPhoneNumber,
              to: formattedPhone
            });
            
            console.log(`Shipped SMS sent to ${formattedPhone}`);
          }
        }
        
        // Send WhatsApp notification
        if (order.customerPhone && twilioClient) {
          const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
          const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
          const whatsappNumber = `whatsapp:${formattedPhone}`;
          const twilioWhatsAppNumber = functions.config().twilio?.whatsapp_number;
          
          if (twilioWhatsAppNumber) {
            const message = `📦 *Order Shipped!*\n\n*Order ID:* ${order.orderId}\n${order.trackingNumber ? `*Tracking Number:* ${order.trackingNumber}\n` : ''}*Status:* 🚚 SHIPPED\n\nYour order is on its way to you! You can track your delivery in the PBMC app.\n\nEstimated delivery: 3-5 business days\n\nPBMC Marketplace 🛍️`;
            
            await twilioClient.messages.create({
              body: message,
              from: twilioWhatsAppNumber,
              to: whatsappNumber
            });
            
            console.log(`Shipped WhatsApp sent to ${whatsappNumber}`);
          }
        }
      } catch (error) {
        console.error(`Error sending shipped notifications for order ${orderId}:`, error);
      }
    }
  });

// ------------------------------
// Cloud Function: Send Order Delivered Notifications
// ------------------------------
exports.sendOrderDeliveredNotifications = functions.firestore
  .document('Orders/{orderId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    // Check if order status changed to 'delivered'
    if (before.status !== 'delivered' && after.status === 'delivered') {
      const orderId = context.params.orderId;
      const order = after;
      
      try {
        console.log(`Order ${orderId} delivered, sending notifications...`);
        
        // Send SMS notification
        if (order.customerPhone && twilioClient) {
          const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
          const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
          const twilioPhoneNumber = functions.config().twilio?.phone_number;
          
          if (twilioPhoneNumber) {
            const message = `✅ Order Delivered!\n\nOrder ID: ${order.orderId}\n\nYour order has been delivered! We hope you love your products.\n\nThank you for shopping with PBMC Marketplace!`;
            
            await twilioClient.messages.create({
              body: message,
              from: twilioPhoneNumber,
              to: formattedPhone
            });
            
            console.log(`Delivered SMS sent to ${formattedPhone}`);
          }
        }
        
        // Send WhatsApp notification
        if (order.customerPhone && twilioClient) {
          const phoneNumber = order.customerPhone || order.shippingAddress?.phone;
          const formattedPhone = phoneNumber.startsWith('+') ? phoneNumber : `+92${phoneNumber.replace(/^0/, '')}`;
          const whatsappNumber = `whatsapp:${formattedPhone}`;
          const twilioWhatsAppNumber = functions.config().twilio?.whatsapp_number;
          
          if (twilioWhatsAppNumber) {
            const message = `✅ *Order Delivered!*\n\n*Order ID:* ${order.orderId}\n*Status:* ✨ DELIVERED\n\nYour order has been successfully delivered!\n\nWe hope you love your products. If you have any questions or concerns, please don't hesitate to reach out.\n\nThank you for choosing PBMC Marketplace! 🛍️💜`;
            
            await twilioClient.messages.create({
              body: message,
              from: twilioWhatsAppNumber,
              to: whatsappNumber
            });
            
            console.log(`Delivered WhatsApp sent to ${whatsappNumber}`);
          }
        }
      } catch (error) {
        console.error(`Error sending delivered notifications for order ${orderId}:`, error);
      }
    }
  });

// Cascade delete bookings when a caretaker is removed
exports.onCaretakerDeleted = functions.firestore
  .document('caretaker_registration/{caretakerId}')
  .onDelete(async (snap, context) => {
    const caretakerId = context.params.caretakerId;
    const batch = admin.firestore().batch();
    
    try {
      // Find all bookings for this caretaker
      const bookingsQuery = admin.firestore()
        .collection('caretaker_bookings')
        .where('caretakerUid', '==', caretakerId);
      
      const bookingsSnapshot = await bookingsQuery.get();
      
      // Delete all bookings in batch
      bookingsSnapshot.forEach(doc => {
        batch.delete(doc.ref);
      });
      
      // Also check for pending verifications to clean up
      const pendingQuery = admin.firestore()
        .collection('caretaker_verification_pending')
        .where('uid', '==', caretakerId);
      
      const pendingSnapshot = await pendingQuery.get();
      
      pendingSnapshot.forEach(doc => {
        batch.delete(doc.ref);
      });
      
      // Commit all deletions
      await batch.commit();
      
      console.log(`✅ Cascade delete completed for caretaker ${caretakerId}. Deleted ${bookingsSnapshot.size} bookings.`);
    } catch (error) {
      console.error(`❌ Error during cascade delete for caretaker ${caretakerId}:`, error);
      throw error;
    }
  });

// Also handle deletion from pending verification collection
exports.onCaretakerVerificationPendingDeleted = functions.firestore
  .document('caretaker_verification_pending/{caretakerId}')
  .onDelete(async (snap, context) => {
    const caretakerId = context.params.caretakerId;
    
    try {
      // Find all bookings for this caretaker
      const bookingsQuery = admin.firestore()
        .collection('caretaker_bookings')
        .where('caretakerUid', '==', caretakerId);
      
      const bookingsSnapshot = await bookingsQuery.get();
      
      if (bookingsSnapshot.size > 0) {
        const batch = admin.firestore().batch();
        
        bookingsSnapshot.forEach(doc => {
          batch.delete(doc.ref);
        });
        
        await batch.commit();
        console.log(`✅ Cascade delete completed for pending caretaker ${caretakerId}. Deleted ${bookingsSnapshot.size} bookings.`);
      }
    } catch (error) {
      console.error(`❌ Error during cascade delete for pending caretaker ${caretakerId}:`, error);
      throw error;
    }
  });

// Export marketplace functions
exports.onOrderCreated = marketplaceOrders.onOrderCreated;
exports.onOrderStatusChanged = marketplaceOrders.onOrderStatusChanged;
exports.updateOrderStatus = marketplaceOrders.updateOrderStatus;

// Export caretaker approval functions
exports.onCaretakerApproved = caretakerApproval.onCaretakerApproved;
exports.onCaretakerRejected = caretakerApproval.onCaretakerRejected;
exports.dailyOrderSummary = marketplaceOrders.dailyOrderSummary;
exports.getOrderStatistics = marketplaceOrders.getOrderStatistics;
