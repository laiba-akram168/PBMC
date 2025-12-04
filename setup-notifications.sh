#!/bin/bash

# PBMC Marketplace Notification Setup Script
# This script helps you set up SMS, WhatsApp, and Email notifications

echo "🚀 PBMC Marketplace Notification Setup"
echo "======================================"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null
then
    echo "❌ Firebase CLI not found. Please install it first:"
    echo "   npm install -g firebase-tools"
    exit 1
fi

echo "✅ Firebase CLI found"
echo ""

# Navigate to functions directory
cd functions || exit

echo "📦 Installing dependencies..."
npm install

echo ""
echo "🔑 Now let's configure your Twilio credentials"
echo ""
echo "You'll need the following from your Twilio account:"
echo "1. Account SID (starts with AC...)"
echo "2. Auth Token"
echo "3. Phone Number (for SMS, e.g., +15551234567)"
echo "4. WhatsApp Number (for WhatsApp, e.g., whatsapp:+14155238886)"
echo ""
echo "Get these from: https://console.twilio.com"
echo ""

read -p "Enter Twilio Account SID: " ACCOUNT_SID
read -p "Enter Twilio Auth Token: " AUTH_TOKEN
read -p "Enter Twilio Phone Number (with country code): " PHONE_NUMBER
read -p "Enter Twilio WhatsApp Number (with 'whatsapp:' prefix): " WHATSAPP_NUMBER

echo ""
echo "📝 Setting Firebase config..."

firebase functions:config:set twilio.account_sid="$ACCOUNT_SID"
firebase functions:config:set twilio.auth_token="$AUTH_TOKEN"
firebase functions:config:set twilio.phone_number="$PHONE_NUMBER"
firebase functions:config:set twilio.whatsapp_number="$WHATSAPP_NUMBER"

echo ""
echo "✅ Twilio configuration complete!"
echo ""

read -p "Do you want to configure email settings now? (y/n): " CONFIGURE_EMAIL

if [ "$CONFIGURE_EMAIL" = "y" ]; then
    echo ""
    echo "📧 Email Configuration"
    echo ""
    echo "You'll need:"
    echo "1. Gmail address"
    echo "2. Gmail App Password (not your regular password)"
    echo ""
    echo "Get app password: https://myaccount.google.com/apppasswords"
    echo ""
    
    read -p "Enter Gmail address: " GMAIL_ADDRESS
    read -p "Enter Gmail App Password: " GMAIL_PASSWORD
    
    echo ""
    echo "⚠️  You need to manually update functions/index.js with these credentials:"
    echo "   user: '$GMAIL_ADDRESS'"
    echo "   pass: '$GMAIL_PASSWORD'"
    echo ""
fi

echo ""
read -p "Deploy functions now? (y/n): " DEPLOY_NOW

if [ "$DEPLOY_NOW" = "y" ]; then
    echo ""
    echo "🚀 Deploying functions..."
    cd ..
    firebase deploy --only functions
    echo ""
    echo "✅ Functions deployed successfully!"
else
    echo ""
    echo "📝 To deploy later, run:"
    echo "   firebase deploy --only functions"
fi

echo ""
echo "🎉 Setup complete!"
echo ""
echo "📚 Next steps:"
echo "1. Update email credentials in functions/index.js"
echo "2. Test with a sandbox number (Twilio Console)"
echo "3. Place a test order and check notifications"
echo ""
echo "📖 Full documentation: NOTIFICATION_SETUP.md"
echo ""
