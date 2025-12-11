/**
 * Test Twilio Configuration
 * Run: node test-twilio.js
 */

require('dotenv').config();
const twilio = require('twilio');

const ACCOUNT_SID = process.env.TWILIO_ACCOUNT_SID;
const AUTH_TOKEN = process.env.TWILIO_AUTH_TOKEN;
const PHONE_NUMBER = process.env.TWILIO_PHONE_NUMBER;
const WHATSAPP_NUMBER = process.env.TWILIO_WHATSAPP_NUMBER;

console.log('🧪 Testing Twilio Configuration\n');

// Check if credentials are set
if (!ACCOUNT_SID || ACCOUNT_SID === 'your_account_sid_here') {
  console.log('❌ TWILIO_ACCOUNT_SID not set in .env file');
  console.log('   Get it from: https://console.twilio.com\n');
  process.exit(1);
}

if (!AUTH_TOKEN || AUTH_TOKEN === 'your_auth_token_here') {
  console.log('❌ TWILIO_AUTH_TOKEN not set in .env file');
  console.log('   Get it from: https://console.twilio.com\n');
  process.exit(1);
}

console.log('✅ Account SID:', ACCOUNT_SID);
console.log('✅ Auth Token:', AUTH_TOKEN.substring(0, 8) + '...');
console.log('✅ Phone Number:', PHONE_NUMBER || 'Not set');
console.log('✅ WhatsApp Number:', WHATSAPP_NUMBER || 'Not set');
console.log('');

// Initialize Twilio client
let client;
try {
  client = twilio(ACCOUNT_SID, AUTH_TOKEN);
  console.log('✅ Twilio client initialized\n');
} catch (error) {
  console.log('❌ Failed to initialize Twilio client');
  console.log('   Error:', error.message);
  process.exit(1);
}

// Test SMS
async function testSMS() {
  if (!PHONE_NUMBER || PHONE_NUMBER === '+1234567890') {
    console.log('⚠️  Skipping SMS test - TWILIO_PHONE_NUMBER not configured\n');
    return;
  }

  console.log('📱 Testing SMS...');
  
  const testPhone = process.argv[2];
  if (!testPhone) {
    console.log('   Usage: node test-twilio.js +923001234567');
    console.log('   (Replace with your verified phone number)\n');
    return;
  }

  try {
    const message = await client.messages.create({
      body: '🧪 PBMC Test SMS - Your Twilio is working! Order notifications will be sent from this number.',
      from: PHONE_NUMBER,
      to: testPhone
    });

    console.log('   ✅ SMS sent successfully!');
    console.log('   Message SID:', message.sid);
    console.log('   Status:', message.status);
    console.log('   Check your phone:', testPhone);
    console.log('');
  } catch (error) {
    console.log('   ❌ SMS failed:', error.message);
    if (error.code === 21608) {
      console.log('   → You need to verify this number in Twilio console (trial account)');
      console.log('   → Or upgrade to send to any number');
    }
    console.log('');
  }
}

// Test WhatsApp
async function testWhatsApp() {
  if (!WHATSAPP_NUMBER || WHATSAPP_NUMBER === 'whatsapp:+14155238886') {
    console.log('⚠️  Using default WhatsApp sandbox number');
    console.log('   Make sure you\'ve joined the sandbox first!\n');
  } else {
    console.log('📱 Testing WhatsApp...');
  }

  const testPhone = process.argv[2];
  if (!testPhone) {
    console.log('   Usage: node test-twilio.js +923001234567');
    console.log('   (Replace with your phone number)\n');
    console.log('   ⚠️  For sandbox: Send "join [code]" to WhatsApp sandbox number first!\n');
    return;
  }

  const whatsappTo = testPhone.startsWith('whatsapp:') ? testPhone : `whatsapp:${testPhone}`;

  try {
    const message = await client.messages.create({
      body: '🧪 *PBMC Test WhatsApp* - Your Twilio WhatsApp is working! Order notifications will be sent from this number. 🎉',
      from: WHATSAPP_NUMBER || 'whatsapp:+14155238886',
      to: whatsappTo
    });

    console.log('   ✅ WhatsApp sent successfully!');
    console.log('   Message SID:', message.sid);
    console.log('   Status:', message.status);
    console.log('   Check WhatsApp on:', testPhone);
    console.log('');
  } catch (error) {
    console.log('   ❌ WhatsApp failed:', error.message);
    if (error.message.includes('not a valid WhatsApp recipient')) {
      console.log('   → Did you join the WhatsApp sandbox?');
      console.log('   → Send "join [code]" to', WHATSAPP_NUMBER || 'whatsapp:+14155238886');
      console.log('   → Get code from: https://console.twilio.com/us1/develop/sms/try-it-out/whatsapp-learn');
    }
    console.log('');
  }
}

// Run tests
async function runTests() {
  try {
    await testSMS();
    await testWhatsApp();
    
    console.log('════════════════════════════════════════');
    console.log('✅ Twilio configuration test complete!');
    console.log('');
    console.log('Next steps:');
    console.log('1. Fix any errors shown above');
    console.log('2. Start notification worker: node notification-worker.js');
    console.log('3. Place a test order in your Flutter app');
    console.log('════════════════════════════════════════\n');
  } catch (error) {
    console.log('❌ Test failed:', error.message);
  }
}

runTests();
