@echo off
REM PBMC Marketplace Notification Setup Script for Windows
REM This script helps you set up SMS, WhatsApp, and Email notifications

echo.
echo 🚀 PBMC Marketplace Notification Setup
echo ======================================
echo.

REM Check if Firebase CLI is installed
where firebase >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Firebase CLI not found. Please install it first:
    echo    npm install -g firebase-tools
    pause
    exit /b 1
)

echo ✅ Firebase CLI found
echo.

REM Navigate to functions directory
cd functions
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Functions directory not found
    pause
    exit /b 1
)

echo 📦 Installing dependencies...
call npm install

echo.
echo 🔑 Now let's configure your Twilio credentials
echo.
echo You'll need the following from your Twilio account:
echo 1. Account SID (starts with AC...)
echo 2. Auth Token
echo 3. Phone Number (for SMS, e.g., +15551234567)
echo 4. WhatsApp Number (for WhatsApp, e.g., whatsapp:+14155238886)
echo.
echo Get these from: https://console.twilio.com
echo.

set /p ACCOUNT_SID="Enter Twilio Account SID: "
set /p AUTH_TOKEN="Enter Twilio Auth Token: "
set /p PHONE_NUMBER="Enter Twilio Phone Number (with country code): "
set /p WHATSAPP_NUMBER="Enter Twilio WhatsApp Number (with 'whatsapp:' prefix): "

echo.
echo 📝 Setting Firebase config...

call firebase functions:config:set twilio.account_sid="%ACCOUNT_SID%"
call firebase functions:config:set twilio.auth_token="%AUTH_TOKEN%"
call firebase functions:config:set twilio.phone_number="%PHONE_NUMBER%"
call firebase functions:config:set twilio.whatsapp_number="%WHATSAPP_NUMBER%"

echo.
echo ✅ Twilio configuration complete!
echo.

set /p CONFIGURE_EMAIL="Do you want to configure email settings now? (y/n): "

if /i "%CONFIGURE_EMAIL%"=="y" (
    echo.
    echo 📧 Email Configuration
    echo.
    echo You'll need:
    echo 1. Gmail address
    echo 2. Gmail App Password (not your regular password^)
    echo.
    echo Get app password: https://myaccount.google.com/apppasswords
    echo.
    
    set /p GMAIL_ADDRESS="Enter Gmail address: "
    set /p GMAIL_PASSWORD="Enter Gmail App Password: "
    
    echo.
    echo ⚠️  You need to manually update functions/index.js with these credentials:
    echo    user: '%GMAIL_ADDRESS%'
    echo    pass: '%GMAIL_PASSWORD%'
    echo.
)

echo.
set /p DEPLOY_NOW="Deploy functions now? (y/n): "

if /i "%DEPLOY_NOW%"=="y" (
    echo.
    echo 🚀 Deploying functions...
    cd ..
    call firebase deploy --only functions
    echo.
    echo ✅ Functions deployed successfully!
) else (
    echo.
    echo 📝 To deploy later, run:
    echo    firebase deploy --only functions
)

echo.
echo 🎉 Setup complete!
echo.
echo 📚 Next steps:
echo 1. Update email credentials in functions/index.js
echo 2. Test with a sandbox number (Twilio Console)
echo 3. Place a test order and check notifications
echo.
echo 📖 Full documentation: NOTIFICATION_SETUP.md
echo.

cd ..
pause
