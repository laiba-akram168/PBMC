/**
 * PBMC Notification Worker
 * Watches Firestore for pending notifications and sends them
 * Run: node notification-worker.js
 * 
 * This is a FREE alternative to Firebase Cloud Functions
 * Keep this running in the background to process notifications
 */

// Load environment variables from .env file
require('dotenv').config();

const admin = require('firebase-admin');
const nodemailer = require('nodemailer');

// Initialize Firebase Admin
const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
}

const db = admin.firestore();

// Email configuration (Gmail)
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: process.env.EMAIL_USER || 'your_email@gmail.com', // Replace with your Gmail
    pass: process.env.EMAIL_PASSWORD || 'your_app_password' // Replace with Gmail App Password
  }
});

// Twilio configuration (optional - for SMS/WhatsApp)
let twilioClient = null;
const TWILIO_ACCOUNT_SID = process.env.TWILIO_ACCOUNT_SID;
const TWILIO_AUTH_TOKEN = process.env.TWILIO_AUTH_TOKEN;
const TWILIO_PHONE_NUMBER = process.env.TWILIO_PHONE_NUMBER;
const TWILIO_WHATSAPP_NUMBER = process.env.TWILIO_WHATSAPP_NUMBER;

if (TWILIO_ACCOUNT_SID && TWILIO_AUTH_TOKEN) {
  const twilio = require('twilio');
  twilioClient = twilio(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN);
  console.log('✅ Twilio configured for SMS/WhatsApp');
} else {
  console.log('⚠️  Twilio not configured - SMS/WhatsApp disabled');
}

// Send order confirmation email
async function sendOrderEmail(notification) {
  const { customerEmail, customerName, orderDetails } = notification;
  
  if (!customerEmail) {
    console.log('No email address provided');
    return;
  }

  const productsHtml = orderDetails.products.map(item => `
    <tr>
      <td style="padding: 10px; border-bottom: 1px solid #eee;">${item.name}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: center;">${item.quantity}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.price.toFixed(0)}</td>
      <td style="padding: 10px; border-bottom: 1px solid #eee; text-align: right;">PKR ${item.total.toFixed(0)}</td>
    </tr>
  `).join('');

  const mailOptions = {
    from: 'PBMC Marketplace <' + (process.env.EMAIL_USER || 'noreply@pbmc.com') + '>',
    to: customerEmail,
    subject: `Order Placed - ${orderDetails.orderId}`,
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
            <h1>🛍️ Order Placed Successfully!</h1>
          </div>
          <div class="content">
            <p>Dear ${customerName},</p>
            <p>Thank you for your order! We've received your order and it will be processed soon.</p>
            
            <div class="order-details">
              <h2>Order Details</h2>
              <p><strong>Order ID:</strong> ${orderDetails.orderId}</p>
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
                    <td style="padding: 10px; text-align: right;">PKR ${orderDetails.subtotal.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Tax:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${orderDetails.tax.toFixed(0)}</td>
                  </tr>
                  <tr>
                    <td colspan="3" style="padding: 10px; text-align: right;"><strong>Shipping:</strong></td>
                    <td style="padding: 10px; text-align: right;">PKR ${orderDetails.shippingCost.toFixed(0)}</td>
                  </tr>
                  <tr class="total-row">
                    <td colspan="3" style="padding: 10px; text-align: right; font-size: 18px;"><strong>Total:</strong></td>
                    <td style="padding: 10px; text-align: right; font-size: 18px; color: #5E3A6E;">PKR ${orderDetails.total.toFixed(0)}</td>
                  </tr>
                </tbody>
              </table>
              
              <h3>Shipping Address</h3>
              <p>
                ${orderDetails.shippingAddress.fullName}<br>
                ${orderDetails.shippingAddress.phone}<br>
                ${orderDetails.shippingAddress.addressLine1}<br>
                ${orderDetails.shippingAddress.addressLine2 ? orderDetails.shippingAddress.addressLine2 + '<br>' : ''}
                ${orderDetails.shippingAddress.city}, ${orderDetails.shippingAddress.state} ${orderDetails.shippingAddress.postalCode}<br>
                ${orderDetails.shippingAddress.country}
              </p>
              
              <h3>Payment Method</h3>
              <p>${orderDetails.paymentMethod || 'Cash on Delivery'}</p>
            </div>
            
            <p>We'll notify you once your order is confirmed and shipped. You can track your order status in the PBMC app.</p>
            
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
  console.log(`✅ Email sent to ${customerEmail}`);
}

// Send SMS notification
async function sendOrderSMS(notification) {
  if (!twilioClient || !TWILIO_PHONE_NUMBER) {
    console.log('⚠️  Twilio SMS not configured');
    return;
  }

  const { customerPhone, orderDetails } = notification;
  
  if (!customerPhone) {
    console.log('No phone number provided');
    return;
  }

  // Format phone number for Pakistan (+92)
  const formattedPhone = customerPhone.startsWith('+') 
    ? customerPhone 
    : `+92${customerPhone.replace(/^0/, '')}`;

  const message = `🛍️ Order Placed!\n\nOrder ID: ${orderDetails.orderId}\nTotal: PKR ${orderDetails.total.toFixed(0)}\n\nYour order will be processed soon. Track it in the PBMC app.\n\nThank you!`;

  await twilioClient.messages.create({
    body: message,
    from: TWILIO_PHONE_NUMBER,
    to: formattedPhone
  });

  console.log(`✅ SMS sent to ${formattedPhone}`);
}

// Send WhatsApp notification
async function sendOrderWhatsApp(notification) {
  if (!twilioClient || !TWILIO_WHATSAPP_NUMBER) {
    console.log('⚠️  Twilio WhatsApp not configured');
    return;
  }

  const { customerPhone, orderDetails } = notification;
  
  if (!customerPhone) {
    console.log('No phone number provided');
    return;
  }

  // Format phone number for Pakistan (+92)
  const formattedPhone = customerPhone.startsWith('+') 
    ? customerPhone 
    : `+92${customerPhone.replace(/^0/, '')}`;
  
  const whatsappNumber = `whatsapp:${formattedPhone}`;

  const productsText = orderDetails.products.map(item => 
    `• ${item.name} x${item.quantity} - PKR ${item.total.toFixed(0)}`
  ).join('\n');

  const message = `🛍️ *Order Placed Successfully!*\n\n*Order ID:* ${orderDetails.orderId}\n*Status:* ⏳ PENDING\n\n*Items:*\n${productsText}\n\n*Subtotal:* PKR ${orderDetails.subtotal.toFixed(0)}\n*Tax:* PKR ${orderDetails.tax.toFixed(0)}\n*Shipping:* PKR ${orderDetails.shippingCost.toFixed(0)}\n*Total:* PKR ${orderDetails.total.toFixed(0)}\n\n*Shipping Address:*\n${orderDetails.shippingAddress.fullName}\n${orderDetails.shippingAddress.addressLine1}\n${orderDetails.shippingAddress.city}, ${orderDetails.shippingAddress.state}\n\n*Payment:* ${orderDetails.paymentMethod || 'Cash on Delivery'}\n\nWe'll notify you once your order is confirmed. Track your order in the PBMC app.\n\nThank you for shopping with us! 🙏`;

  await twilioClient.messages.create({
    body: message,
    from: TWILIO_WHATSAPP_NUMBER,
    to: whatsappNumber
  });

  console.log(`✅ WhatsApp sent to ${whatsappNumber}`);
}

// Process a notification
async function processNotification(doc) {
  const notification = doc.data();
  const notificationId = doc.id;

  console.log(`\n📧 Processing notification: ${notificationId}`);
  console.log(`   Type: ${notification.type}`);
  console.log(`   Order ID: ${notification.orderId}`);

  try {
    // Send email
    await sendOrderEmail(notification);

    // Send SMS if configured
    if (notification.customerPhone && twilioClient) {
      try {
        await sendOrderSMS(notification);
      } catch (error) {
        console.error('Error sending SMS:', error.message);
      }
    }

    // Send WhatsApp if configured
    if (notification.customerPhone && twilioClient) {
      try {
        await sendOrderWhatsApp(notification);
      } catch (error) {
        console.error('Error sending WhatsApp:', error.message);
      }
    }

    // Mark notification as sent
    await doc.ref.update({
      status: 'sent',
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`✅ Notification ${notificationId} processed successfully`);
  } catch (error) {
    console.error(`❌ Error processing notification ${notificationId}:`, error);
    
    // Mark as failed
    await doc.ref.update({
      status: 'failed',
      error: error.message,
      failedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
}

// Watch for new notifications
async function startWatcher() {
  console.log('🚀 PBMC Notification Worker Started');
  console.log('👀 Watching for new notifications...\n');

  const query = db.collection('notifications_queue')
    .where('status', '==', 'pending')
    .orderBy('createdAt', 'asc');

  // Listen for new pending notifications
  const unsubscribe = query.onSnapshot(async (snapshot) => {
    if (snapshot.empty) {
      return;
    }

    console.log(`📬 Found ${snapshot.size} pending notification(s)`);

    for (const doc of snapshot.docs) {
      await processNotification(doc);
    }
  }, (error) => {
    console.error('Error watching notifications:', error);
  });

  // Keep the process running
  process.on('SIGINT', () => {
    console.log('\n👋 Shutting down notification worker...');
    unsubscribe();
    process.exit(0);
  });
}

// Start the worker
startWatcher().catch(console.error);
