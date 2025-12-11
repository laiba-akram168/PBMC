const admin = require('firebase-admin');

// Initialize Firebase Admin
try {
  admin.initializeApp();
} catch (e) {
  // Already initialized
}

const db = admin.firestore();

async function checkDoctorVerificationStatus() {
  console.log('\n🔍 Checking Doctor Verification Status...\n');

  try {
    // Get all approved doctors
    const doctorsSnapshot = await db.collection('Doctors')
      .where('approvalStatus', '==', 'approved')
      .get();

    if (doctorsSnapshot.empty) {
      console.log('ℹ️  No approved doctors found.');
      return;
    }

    console.log(`Found ${doctorsSnapshot.size} approved doctor(s):\n`);

    doctorsSnapshot.forEach(doc => {
      const data = doc.data();
      console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      console.log(`👨‍⚕️  Doctor: ${data.name}`);
      console.log(`📧 Email: ${data.email}`);
      console.log(`🆔 UID: ${doc.id}`);
      console.log(`✅ Approved: ${data.approvedAt?.toDate() || 'N/A'}`);
      
      if (data.verificationEmailSent) {
        console.log(`📬 Email Sent: ✅ YES`);
        console.log(`⏰ Sent At: ${data.verificationEmailSentAt?.toDate() || 'N/A'}`);
      } else {
        console.log(`📬 Email Sent: ❌ NO`);
        if (data.verificationEmailError) {
          console.log(`⚠️  Error: ${data.verificationEmailError}`);
        }
      }
      console.log('');
    });

    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

  } catch (error) {
    console.error('❌ Error:', error.message);
  }

  process.exit(0);
}

checkDoctorVerificationStatus();
