// Test script to verify Firebase Admin setup
// Run: node test-admin-setup.js

require('dotenv').config({ path: '.env.local' });
const admin = require('firebase-admin');

console.log('🧪 Testing Firebase Admin Setup...\n');

// Check environment variables
console.log('📋 Checking environment variables:');
console.log('  FIREBASE_PROJECT_ID:', process.env.FIREBASE_PROJECT_ID ? '✅' : '❌');
console.log('  FIREBASE_CLIENT_EMAIL:', process.env.FIREBASE_CLIENT_EMAIL ? '✅' : '❌');
console.log('  FIREBASE_PRIVATE_KEY:', process.env.FIREBASE_PRIVATE_KEY ? '✅ (exists)' : '❌');
console.log();

try {
  // Initialize Firebase Admin
  if (!admin.apps.length) {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        privateKey: process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
      }),
    });
    console.log('✅ Firebase Admin initialized successfully!\n');
  }

  // Test auth access
  console.log('🔐 Testing Firebase Auth access...');
  admin.auth().listUsers(1)
    .then(() => {
      console.log('✅ Firebase Auth access confirmed!\n');
      console.log('🎉 Setup is complete and working!\n');
      console.log('You can now:');
      console.log('  1. Start the admin panel: npm run dev');
      console.log('  2. Approve a doctor');
      console.log('  3. Doctor will receive verification email\n');
      process.exit(0);
    })
    .catch((error) => {
      console.error('❌ Firebase Auth access failed:', error.message);
      console.log('\n⚠️  Check your Firebase project permissions\n');
      process.exit(1);
    });

} catch (error) {
  console.error('❌ Error:', error.message);
  console.log('\n📝 Fix:');
  console.log('  1. Check .env.local file exists');
  console.log('  2. Verify all credentials are correct');
  console.log('  3. Make sure private key is properly formatted\n');
  process.exit(1);
}
