const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require('nodemailer');

// Email configuration
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: process.env.GMAIL_USER,
    pass: process.env.GMAIL_PASS
  }
});

// Listen for changes in doctor verification status
exports.onDoctorVerificationUpdate = functions.firestore
  .document('doctor_verifications/{doctorId}')
  .onUpdate(async (change, context) => {
    const newData = change.after.data();
    const previousData = change.before.data();
    const doctorId = context.params.doctorId;

    // Only proceed if status is changed to 'approved'
    if (newData.status === 'approved' && previousData.status !== 'approved') {
      try {
        // Get doctor details
        const doctorSnapshot = await admin.firestore()
          .collection('Doctors')
          .doc(doctorId)
          .get();

        if (!doctorSnapshot.exists) {
          console.error('Doctor document not found:', doctorId);
          return null;
        }

        const doctorData = doctorSnapshot.data();
        
        // Send approval email
        const mailOptions = {
          from: process.env.GMAIL_USER,
          to: doctorData.email,
          subject: 'PBMC: Your Doctor Account Has Been Approved! 🎉',
          html: `
            <div style="font-family: Arial, sans-serif; padding: 20px; max-width: 600px; margin: 0 auto;">
              <h2 style="color: #2c3e50; text-align: center;">Congratulations, Dr. ${doctorData.name}! 🎉</h2>
              
              <p style="color: #34495e; font-size: 16px; line-height: 1.5;">
                Great news! Your PBMC doctor account has been approved. You can now access all features of the platform
                and start providing your valuable services to our community.
              </p>

              <div style="background-color: #f8f9fa; padding: 15px; border-radius: 5px; margin: 20px 0;">
                <h3 style="color: #2c3e50; margin-top: 0;">What's Next?</h3>
                <ul style="color: #34495e;">
                  <li>Log in to your account</li>
                  <li>Complete your profile information</li>
                  <li>Set your availability schedule</li>
                  <li>Start connecting with patients</li>
                </ul>
              </div>

              <p style="color: #34495e; font-size: 16px;">
                If you have any questions or need assistance, please don't hesitate to contact our support team.
              </p>

              <div style="text-align: center; margin-top: 30px;">
                <p style="color: #7f8c8d; font-size: 12px;">
                  This is an automated message, please do not reply directly to this email.
                </p>
              </div>
            </div>
          `
        };

        await transporter.sendMail(mailOptions);

        // Update doctor's verification status in main profile
        await admin.firestore()
          .collection('Doctors')
          .doc(doctorId)
          .update({
            isVerified: true,
            verificationStatus: 'approved',
            updatedAt: admin.firestore.FieldValue.serverTimestamp()
          });

        return { success: true };
      } catch (error) {
        console.error('Error sending approval email:', error);
        return { error: error.message };
      }
    }

    return null;
  });