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

// Email template for caretaker approval
const getApprovalEmailTemplate = (caretakerName, loginLink) => {
  return `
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
            border-bottom: 3px solid #7CB8A5;
            padding-bottom: 20px;
          }
          .header h1 {
            color: #2C4A3E;
            margin: 0;
            font-size: 28px;
          }
          .header p {
            color: #7CB8A5;
            margin: 10px 0 0 0;
            font-size: 14px;
          }
          .content {
            line-height: 1.8;
            color: #555;
          }
          .greeting {
            font-size: 18px;
            color: #2C4A3E;
            margin: 20px 0;
            font-weight: 600;
          }
          .message {
            font-size: 14px;
            margin: 15px 0;
            text-align: justify;
          }
          .highlight {
            background-color: #F0F9F4;
            border-left: 4px solid #7CB8A5;
            padding: 15px;
            margin: 20px 0;
            border-radius: 4px;
          }
          .highlight ul {
            margin: 10px 0;
            padding-left: 20px;
          }
          .highlight li {
            margin: 8px 0;
            color: #2C4A3E;
          }
          .cta-button {
            display: inline-block;
            background-color: #7CB8A5;
            color: white;
            padding: 14px 40px;
            text-decoration: none;
            border-radius: 8px;
            margin: 20px 0;
            font-weight: 600;
            text-align: center;
          }
          .cta-button:hover {
            background-color: #6a9c8f;
          }
          .footer {
            margin-top: 40px;
            padding-top: 20px;
            border-top: 1px solid #eee;
            text-align: center;
            font-size: 12px;
            color: #999;
          }
          .footer p {
            margin: 5px 0;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h1>🎉 Approval Confirmed!</h1>
            <p>Post Birth Mother Care</p>
          </div>
          
          <div class="content">
            <p class="greeting">Hello ${caretakerName},</p>
            
            <p class="message">
              Great news! Your caretaker registration has been <strong style="color: #7CB8A5;">approved</strong> by our admin team. 
              You can now log in to your account and start providing care services.
            </p>

            <div class="highlight">
              <strong style="color: #2C4A3E;">What's Next?</strong>
              <ul>
                <li>Log in to your caretaker account</li>
                <li>Complete your profile information</li>
                <li>Add your service offerings</li>
                <li>Start accepting care requests</li>
              </ul>
            </div>

            <p class="message">
              Click the button below to log in to your account:
            </p>

            <center>
              <a href="${loginLink}" class="cta-button">Log In to Your Account</a>
            </center>

            <p class="message">
              If you have any questions or need assistance, please don't hesitate to contact our support team.
            </p>

            <p style="margin-top: 30px; color: #999; font-size: 13px;">
              Thank you for joining the PBMC family. We're excited to work with you!
            </p>
          </div>

          <div class="footer">
            <p>&copy; 2026 Post Birth Mother Care (PBMC). All rights reserved.</p>
            <p>This is an automated message. Please do not reply to this email.</p>
          </div>
        </div>
      </body>
    </html>
  `;
};

// Cloud Function: Send approval email when caretaker is approved
exports.onCaretakerApproved = functions.firestore
  .document('caretaker_registration/{caretakerId}')
  .onUpdate(async (change, context) => {
    try {
      const beforeData = change.before.data();
      const afterData = change.after.data();
      const caretakerId = context.params.caretakerId;

      // Check if isApproved changed from false to true
      if (!beforeData.isApproved && afterData.isApproved) {
        console.log(`✅ Caretaker ${caretakerId} has been approved`);

        const email = afterData.email;
        const firstName = afterData.firstName;
        const lastName = afterData.lastName;
        const caretakerName = `${firstName} ${lastName}`;
        
        // Login link (adjust URL based on your app)
        const loginLink = 'https://your-pbmc-app.com/caretaker/login';

        // Email content
        const htmlContent = getApprovalEmailTemplate(caretakerName, loginLink);

        // Send email
        const mailOptions = {
          from: process.env.EMAIL_USER,
          to: email,
          subject: '🎉 Your PBMC Registration is Approved!',
          html: htmlContent,
        };

        await transporter.sendMail(mailOptions);
        console.log(`✅ Approval email sent to ${email}`);

        // Update the notification timestamp
        await admin.firestore()
          .collection('caretaker_registration')
          .doc(caretakerId)
          .update({
            approvalEmailSentAt: admin.firestore.FieldValue.serverTimestamp(),
          });

        return { success: true, message: 'Approval email sent' };
      } else if (beforeData.isApproved && !afterData.isApproved) {
        // If approval was revoked, you could send a rejection email here
        console.log(`⚠️ Caretaker ${caretakerId} approval has been revoked`);
      }

      return { success: true, message: 'No action needed' };
    } catch (error) {
      console.error('❌ Error sending approval email:', error);
      throw error;
    }
  });

// Optional: Cloud Function to send rejection email
exports.onCaretakerRejected = functions.firestore
  .document('caretaker_registration/{caretakerId}')
  .onUpdate(async (change, context) => {
    try {
      const beforeData = change.before.data();
      const afterData = change.after.data();
      const caretakerId = context.params.caretakerId;

      // Check if status changed to 'rejected'
      if (beforeData.approvalStatus !== 'rejected' && afterData.approvalStatus === 'rejected') {
        console.log(`❌ Caretaker ${caretakerId} has been rejected`);

        const email = afterData.email;
        const firstName = afterData.firstName;
        const rejectionReason = afterData.rejectionReason || 'Your application did not meet our current requirements.';
        
        const rejectionEmailHtml = `
          <!DOCTYPE html>
          <html>
            <head>
              <style>
                body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; color: #333; background-color: #f5f5f5; }
                .container { max-width: 600px; margin: 20px auto; background-color: white; padding: 40px; border-radius: 12px; }
                .header { text-align: center; margin-bottom: 30px; border-bottom: 3px solid #E53E3E; padding-bottom: 20px; }
                .header h1 { color: #2C4A3E; margin: 0; }
                .message { line-height: 1.8; color: #555; }
              </style>
            </head>
            <body>
              <div class="container">
                <div class="header">
                  <h1>Application Status Update</h1>
                </div>
                <div class="message">
                  <p>Hello ${firstName},</p>
                  <p>Thank you for your interest in joining PBMC as a caretaker. We appreciate the time and effort you invested in your application.</p>
                  <p><strong>Reason:</strong> ${rejectionReason}</p>
                  <p>If you'd like to reapply or need more information, please contact our support team.</p>
                  <p>Best regards,<br>PBMC Team</p>
                </div>
              </div>
            </body>
          </html>
        `;

        const mailOptions = {
          from: process.env.EMAIL_USER,
          to: email,
          subject: 'PBMC Registration Status Update',
          html: rejectionEmailHtml,
        };

        await transporter.sendMail(mailOptions);
        console.log(`✅ Rejection email sent to ${email}`);

        return { success: true, message: 'Rejection email sent' };
      }

      return { success: true, message: 'No action needed' };
    } catch (error) {
      console.error('❌ Error sending rejection email:', error);
      throw error;
    }
  });
