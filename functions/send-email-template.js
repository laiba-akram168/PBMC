const functions = require('firebase-functions');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');

// Initialize Firebase Admin SDK
if (!admin.apps.length) {
  admin.initializeApp();
}

// Configure email transporter
const transporter = nodemailer.createTransport({
  service: process.env.EMAIL_SERVICE || 'gmail',
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASSWORD,
  },
});

// Email templates
const emailTemplates = {
  caretaker_approval: {
    subject: 'Welcome to PBMC - Your Registration is Approved! ✅',
    getHtml: (data) => `
      <!DOCTYPE html>
      <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            body {
              font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
              color: #333;
              background-color: #f5f5f5;
              margin: 0;
              padding: 0;
            }
            .container {
              max-width: 600px;
              margin: 20px auto;
              background-color: white;
              padding: 40px;
              border-radius: 12px;
              box-shadow: 0 4px 6px rgba(0,0,0,0.1);
            }
            .header {
              text-align: center;
              margin-bottom: 30px;
              border-bottom: 3px solid #51395E;
              padding-bottom: 20px;
            }
            .header h1 {
              color: #51395E;
              margin: 10px 0;
              font-size: 28px;
            }
            .header-subtitle {
              color: #999;
              font-size: 14px;
              margin: 0;
            }
            .success-badge {
              display: inline-block;
              background-color: #4CAF50;
              color: white;
              padding: 8px 16px;
              border-radius: 20px;
              font-weight: bold;
              margin-top: 10px;
              font-size: 12px;
            }
            .content {
              line-height: 1.7;
              color: #555;
              font-size: 15px;
            }
            .content p {
              margin: 15px 0;
            }
            .greeting {
              color: #51395E;
              font-weight: bold;
              font-size: 18px;
            }
            .highlight {
              color: #51395E;
              font-weight: bold;
            }
            .feature-list {
              background-color: #f9f9f9;
              border-left: 4px solid #51395E;
              padding: 15px 20px;
              margin: 20px 0;
              border-radius: 4px;
            }
            .feature-list ul {
              margin: 0;
              padding-left: 20px;
            }
            .feature-list li {
              margin: 8px 0;
              color: #555;
            }
            .cta-button {
              display: inline-block;
              background: linear-gradient(135deg, #51395E 0%, #6b4a7a 100%);
              color: white;
              padding: 14px 40px;
              text-decoration: none;
              border-radius: 6px;
              margin-top: 25px;
              font-weight: bold;
              font-size: 15px;
              box-shadow: 0 4px 6px rgba(81, 57, 94, 0.3);
              transition: transform 0.2s;
            }
            .cta-button:hover {
              transform: translateY(-2px);
            }
            .button-container {
              text-align: center;
              margin: 30px 0;
            }
            .divider {
              border: none;
              border-top: 1px solid #eee;
              margin: 30px 0;
            }
            .footer {
              margin-top: 30px;
              padding-top: 20px;
              border-top: 1px solid #eee;
              text-align: center;
              font-size: 12px;
              color: #999;
            }
            .footer p {
              margin: 5px 0;
            }
            .support-section {
              background-color: #f0f8ff;
              border: 1px solid #e0e8ff;
              padding: 15px 20px;
              border-radius: 6px;
              margin: 20px 0;
              font-size: 13px;
              color: #555;
            }
            .support-section strong {
              color: #51395E;
            }
            .emoji {
              font-size: 24px;
              margin-right: 5px;
            }
          </style>
        </head>
        <body>
          <div class="container">
            <!-- Header -->
            <div class="header">
              <div style="font-size: 48px; margin-bottom: 10px;">✅</div>
              <h1>Welcome to PBMC!</h1>
              <p class="header-subtitle">Your registration has been approved</p>
              <div class="success-badge">REGISTRATION APPROVED</div>
            </div>
            
            <!-- Main Content -->
            <div class="content">
              <p class="greeting">Hi ${data.firstName},</p>
              
              <p>Congratulations! 🎉 Your caretaker registration has been <span class="highlight">successfully approved</span> by our admin team.</p>
              
              <p>You are now ready to start offering your services and connecting with families in need of quality childcare. Here's what you can do next:</p>
              
              <div class="feature-list">
                <ul>
                  <li><span class="emoji">✨</span> <strong>Complete Your Profile</strong> - Add photos and additional details about your experience</li>
                  <li><span class="emoji">📅</span> <strong>Manage Availability</strong> - Set your working hours and service schedules</li>
                  <li><span class="emoji">💰</span> <strong>Set Your Rates</strong> - Define service pricing and packages</li>
                  <li><span class="emoji">📱</span> <strong>Connect with Mothers</strong> - Start receiving booking requests</li>
                  <li><span class="emoji">⭐</span> <strong>Build Your Reputation</strong> - Earn positive reviews and ratings</li>
                </ul>
              </div>
              
              <p>To get started, log in to your account using the credentials you provided during registration:</p>
              
              <p style="margin: 15px 0; padding: 12px; background-color: #f5f5f5; border-radius: 4px; font-family: monospace; color: #555;">
                <strong>Email:</strong> ${data.email}
              </p>
              
              <div class="button-container">
                <a href="https://pbmc-fd391.web.app/caretaker-login" class="cta-button">
                  🔐 Login to Your Account
                </a>
              </div>
              
              <hr class="divider">
              
              <p>Your account includes:</p>
              <ul style="color: #555; line-height: 1.8;">
                <li>📊 Dashboard to track bookings and earnings</li>
                <li>💬 Direct messaging with mothers</li>
                <li>📱 Mobile app access for on-the-go management</li>
                <li>⭐ Reviews and ratings system</li>
                <li>🛡️ Insurance and liability protection</li>
              </ul>
              
              <div class="support-section">
                <p><strong>Need Help Getting Started?</strong></p>
                <p>Our support team is here to help! If you have any questions or need assistance setting up your profile, please don't hesitate to reach out.</p>
                <p><strong>📧 Email:</strong> support@pbmc.com<br>
                <strong>📱 Phone:</strong> +92 (XXX) XXX-XXXX<br>
                <strong>⏰ Available:</strong> 24/7 Support</p>
              </div>
              
              <p style="margin-top: 25px; color: #666;">Best regards,<br><strong>The PBMC Team</strong></p>
            </div>
            
            <!-- Footer -->
            <div class="footer">
              <p>© 2025 Post Birth Mother Care (PBMC). All rights reserved.</p>
              <p>This is an automated email. Please do not reply directly to this message.</p>
              <p style="margin-top: 10px; color: #ccc;">
                <a href="https://pbmc-fd391.web.app/privacy" style="color: #51395E; text-decoration: none;">Privacy Policy</a> | 
                <a href="https://pbmc-fd391.web.app/terms" style="color: #51395E; text-decoration: none;">Terms of Service</a>
              </p>
            </div>
          </div>
        </body>
      </html>
    `,
  },
  
  caretaker_rejection: {
    subject: 'Update on Your PBMC Caretaker Application',
    getHtml: (data) => `
      <!DOCTYPE html>
      <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            body {
              font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
              color: #333;
              background-color: #f5f5f5;
              margin: 0;
              padding: 0;
            }
            .container {
              max-width: 600px;
              margin: 20px auto;
              background-color: white;
              padding: 40px;
              border-radius: 12px;
              box-shadow: 0 4px 6px rgba(0,0,0,0.1);
            }
            .header {
              text-align: center;
              margin-bottom: 30px;
              border-bottom: 3px solid #ff9800;
              padding-bottom: 20px;
            }
            .header h1 {
              color: #ff9800;
              margin: 10px 0;
              font-size: 28px;
            }
            .content {
              line-height: 1.7;
              color: #555;
              font-size: 15px;
            }
            .content p {
              margin: 15px 0;
            }
            .reason-box {
              background-color: #fff3e0;
              border-left: 4px solid #ff9800;
              padding: 15px 20px;
              margin: 20px 0;
              border-radius: 4px;
            }
            .reason-box strong {
              color: #ff9800;
              display: block;
              margin-bottom: 8px;
            }
            .next-steps {
              background-color: #f0f8ff;
              border-left: 4px solid #2196F3;
              padding: 15px 20px;
              margin: 20px 0;
              border-radius: 4px;
            }
            .next-steps strong {
              color: #2196F3;
              display: block;
              margin-bottom: 8px;
            }
            .button-container {
              text-align: center;
              margin: 30px 0;
            }
            .cta-button {
              display: inline-block;
              background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
              color: white;
              padding: 14px 40px;
              text-decoration: none;
              border-radius: 6px;
              font-weight: bold;
              font-size: 15px;
              box-shadow: 0 4px 6px rgba(33, 150, 243, 0.3);
            }
            .footer {
              margin-top: 30px;
              padding-top: 20px;
              border-top: 1px solid #eee;
              text-align: center;
              font-size: 12px;
              color: #999;
            }
          </style>
        </head>
        <body>
          <div class="container">
            <div class="header">
              <div style="font-size: 48px; margin-bottom: 10px;">📝</div>
              <h1>Application Status Update</h1>
            </div>
            
            <div class="content">
              <p>Hi ${data.firstName},</p>
              
              <p>Thank you for submitting your application to become a PBMC caretaker. We have carefully reviewed your application and unfortunately, we are unable to proceed at this time.</p>
              
              <div class="reason-box">
                <strong>Reason:</strong>
                ${data.rejectionReason || 'Your application did not meet our current requirements.'}
              </div>
              
              <p>We understand this may be disappointing, but this decision helps us maintain the highest standards of quality and safety for the families we serve.</p>
              
              <div class="next-steps">
                <strong>What You Can Do Next:</strong>
                <p style="margin: 8px 0;">
                  We encourage you to reapply after addressing the concerns mentioned above. You are welcome to:
                </p>
                <ul style="margin: 8px 0; padding-left: 20px;">
                  <li>Address the issues mentioned in the rejection reason</li>
                  <li>Gather additional documentation or certifications</li>
                  <li>Resubmit your application once ready</li>
                  <li>Contact our support team for guidance</li>
                </ul>
              </div>
              
              <p><strong>Questions?</strong> Our support team is ready to help clarify the decision or guide you on how to improve your application for future submission.</p>
              
              <div class="button-container">
                <a href="mailto:support@pbmc.com?subject=Caretaker Application - ${data.firstName}" class="cta-button">
                  📧 Contact Support
                </a>
              </div>
              
              <p>We appreciate your interest in PBMC and hope to welcome you to our community in the future.</p>
              
              <p>Best regards,<br><strong>The PBMC Team</strong></p>
            </div>
            
            <div class="footer">
              <p>© 2025 Post Birth Mother Care (PBMC). All rights reserved.</p>
              <p>This is an automated email. Please do not reply directly to this message.</p>
            </div>
          </div>
        </body>
      </html>
    `,
  },
};

/**
 * Cloud Function: Send email with Firebase template
 * 
 * Usage:
 * const sendEmail = require('./send-email');
 * 
 * sendEmail({
 *   to: 'email@example.com',
 *   templateId: 'caretaker_approval',
 *   data: {
 *     firstName: 'John',
 *     email: 'john@example.com'
 *   }
 * })
 */
exports.sendEmail = functions.https.onCall(async (data, context) => {
  try {
    const { to, templateId, templateData } = data;

    // Validate input
    if (!to || !templateId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing required parameters: to, templateId'
      );
    }

    // Get template
    const template = emailTemplates[templateId];
    if (!template) {
      throw new functions.https.HttpsError(
        'not-found',
        `Template "${templateId}" not found`
      );
    }

    // Generate email content
    const subject = template.subject;
    const html = template.getHtml(templateData || {});

    // Send email
    await transporter.sendMail({
      from: process.env.EMAIL_FROM || process.env.EMAIL_USER,
      to: to,
      subject: subject,
      html: html,
    });

    console.log(`✅ Email sent successfully to ${to} using template: ${templateId}`);

    return {
      success: true,
      message: `Email sent successfully to ${to}`,
      templateId: templateId,
    };
  } catch (error) {
    console.error('Error sending email:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Cloud Function: Send email via HTTP
 * More lightweight option for REST API calls
 */
exports.sendEmailHttp = functions.https.onRequest(async (req, res) => {
  // Enable CORS
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'POST');
  res.set('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    res.status(204).send('');
    return;
  }

  try {
    const { to, templateId, templateData } = req.body;

    // Validate input
    if (!to || !templateId) {
      return res.status(400).json({
        error: 'Missing required parameters: to, templateId',
      });
    }

    // Get template
    const template = emailTemplates[templateId];
    if (!template) {
      return res.status(404).json({
        error: `Template "${templateId}" not found`,
      });
    }

    // Generate email content
    const subject = template.subject;
    const html = template.getHtml(templateData || {});

    // Send email
    await transporter.sendMail({
      from: process.env.EMAIL_FROM || process.env.EMAIL_USER,
      to: to,
      subject: subject,
      html: html,
    });

    console.log(`✅ Email sent successfully to ${to} using template: ${templateId}`);

    return res.status(200).json({
      success: true,
      message: `Email sent successfully to ${to}`,
      templateId: templateId,
    });
  } catch (error) {
    console.error('Error sending email:', error);
    return res.status(500).json({
      error: 'Failed to send email',
      details: error.message,
    });
  }
});

/**
 * Available Templates:
 * - caretaker_approval: Sent when caretaker is approved
 * - caretaker_rejection: Sent when caretaker is rejected
 */
module.exports = {
  sendEmail: exports.sendEmail,
  sendEmailHttp: exports.sendEmailHttp,
};
