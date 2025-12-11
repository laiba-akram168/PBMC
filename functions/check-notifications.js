/**
 * Check and process pending notifications
 * Run: node check-notifications.js
 */

require('dotenv').config();
const admin = require('firebase-admin');

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
}

const db = admin.firestore();

async function checkNotifications() {
  console.log('🔍 Checking for pending notifications...\n');

  try {
    const snapshot = await db.collection('notifications_queue')
      .where('status', '==', 'pending')
      .get();

    if (snapshot.empty) {
      console.log('❌ No pending notifications found');
      console.log('');
      console.log('This means:');
      console.log('1. No orders have been placed yet, OR');
      console.log('2. All notifications have been processed, OR');
      console.log('3. The notification wasn\'t created when order was placed');
      console.log('');
      console.log('Try placing a new order in your Flutter app.');
      return;
    }

    console.log(`✅ Found ${snapshot.size} pending notification(s)\n`);

    snapshot.docs.forEach((doc) => {
      const data = doc.data();
      console.log('📧 Notification ID:', doc.id);
      console.log('   Type:', data.type);
      console.log('   Order ID:', data.orderId);
      console.log('   Customer Email:', data.customerEmail);
      console.log('   Customer Phone:', data.customerPhone);
      console.log('   Status:', data.status);
      console.log('   Created At:', data.createdAt?.toDate());
      console.log('');
    });

    console.log('✅ The notification worker should pick these up automatically');
    console.log('   Make sure notification-worker.js is running!');
  } catch (error) {
    console.error('❌ Error:', error.message);
  }

  process.exit(0);
}

checkNotifications();
