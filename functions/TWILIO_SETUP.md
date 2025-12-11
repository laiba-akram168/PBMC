# 📱 Twilio Setup Guide for PBMC Marketplace

## Get Free $15 Trial Credit

1. **Sign up at Twilio**
   - Go to: https://www.twilio.com/try-twilio
   - Sign up with email (no credit card required for trial)
   - Verify your email and phone number

2. **Get Your Credentials**
   - After signup, you'll see your **Account SID** and **Auth Token**
   - Copy both to your `.env` file:
   ```env
   TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxx
   TWILIO_AUTH_TOKEN=your_auth_token_here
   ```

## Setup SMS Notifications

### Option 1: Free Trial (Test Numbers Only)
During trial, you can only send to **verified phone numbers**:

1. **Verify Your Phone**:
   - Console → Phone Numbers → Verified Caller IDs
   - Add your phone number
   - Enter verification code

2. **Get Trial Number**:
   - Your trial account already has a phone number
   - Find it: Console → Phone Numbers → Manage → Active numbers
   - Copy to `.env`:
   ```env
   TWILIO_PHONE_NUMBER=+1234567890
   ```

### Option 2: Production (Any Number)
To send to ANY customer phone number:

1. **Upgrade Account**:
   - Console → Billing
   - Add payment method (they'll charge $20 minimum)

2. **Buy Phone Number**:
   - Console → Phone Numbers → Buy a number
   - Choose country (Pakistan: +92 numbers available)
   - Cost: ~$1/month + ~$0.0075 per SMS
   - Copy to `.env`:
   ```env
   TWILIO_PHONE_NUMBER=+92xxxxxxxxxx
   ```

## Setup WhatsApp Notifications

### Option 1: WhatsApp Sandbox (FREE - For Testing)
Perfect for development/testing:

1. **Activate Sandbox**:
   - Go to: Console → Messaging → Try it out → Try WhatsApp
   - You'll see a WhatsApp number like `+1 415 523 8886`
   - Copy to `.env`:
   ```env
   TWILIO_WHATSAPP_NUMBER=whatsapp:+14155238886
   ```

2. **Connect Your Test Device**:
   - Send a WhatsApp message to the sandbox number
   - Message format: `join [your-sandbox-code]`
   - Example: `join purple-tiger`
   - Wait for confirmation reply

3. **Test It**:
   - Place an order in your app
   - You'll receive WhatsApp notification on your test device

### Option 2: WhatsApp Business API (Production)
For sending to ANY customer (requires approval):

1. **Apply for WhatsApp Business**:
   - Console → Messaging → WhatsApp → Get started
   - Complete business verification (takes 1-2 weeks)
   - Cost: ~$0.005 per message

2. **Get Your Number**:
   - After approval, you'll get a WhatsApp-enabled number
   - Update `.env` with your business number

## Configuration Summary

Your `.env` file should look like:

```env
# Email
EMAIL_USER=your_email@gmail.com
EMAIL_PASSWORD=your_gmail_app_password

# Twilio SMS
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=your_auth_token_here
TWILIO_PHONE_NUMBER=+1234567890

# Twilio WhatsApp
TWILIO_WHATSAPP_NUMBER=whatsapp:+14155238886
```

## Testing

1. **Start the notification worker**:
   ```bash
   node notification-worker.js
   ```

2. **Place a test order** in your Flutter app

3. **Check the terminal**:
   ```
   📬 Found 1 pending notification(s)
   📧 Processing notification...
   ✅ Email sent to customer@email.com
   ✅ SMS sent to +923001234567
   ✅ WhatsApp sent to whatsapp:+923001234567
   ```

4. **Check your phone** - you should receive:
   - Email (Gmail inbox)
   - SMS (text message)
   - WhatsApp (WhatsApp app)

## Phone Number Formats

The notification worker automatically formats Pakistan numbers:

- Customer enters: `03001234567`
- System converts to: `+923001234567`
- Works with: SMS and WhatsApp

## Costs

| Service | Trial | Production |
|---------|-------|------------|
| Twilio signup | **FREE** + $15 credit | $20 minimum topup |
| Phone number | FREE trial number | ~$1/month |
| SMS per message | FREE (trial) | ~$0.0075 |
| WhatsApp sandbox | **FREE** | N/A |
| WhatsApp Business | N/A | ~$0.005/message |

## Troubleshooting

### "Unable to create record: The 'To' number is not verified"
- You're on trial and can only send to verified numbers
- Solution: Verify the number in Console → Verified Caller IDs

### "Authentication failed"
- Check your Account SID and Auth Token
- Make sure there are no extra spaces in `.env`

### "Invalid 'From' phone number"
- Your TWILIO_PHONE_NUMBER is incorrect
- Find it in: Console → Phone Numbers → Active numbers

### WhatsApp not sending
- For sandbox: Make sure you sent the `join` message first
- Check the sandbox code hasn't changed
- Re-join the sandbox if needed

## Quick Links

- **Twilio Console**: https://console.twilio.com
- **Buy Phone Number**: https://console.twilio.com/us1/develop/phone-numbers/manage/search
- **WhatsApp Sandbox**: https://console.twilio.com/us1/develop/sms/try-it-out/whatsapp-learn
- **API Docs**: https://www.twilio.com/docs/sms/quickstart/node

## Production Checklist

Before going live:
- [ ] Upgrade Twilio account (add payment method)
- [ ] Buy a phone number in your country
- [ ] Test SMS to multiple numbers
- [ ] Apply for WhatsApp Business (if needed)
- [ ] Update `.env` with production credentials
- [ ] Deploy notification-worker to cloud hosting

## Need Help?

Check notification-worker.js terminal for error messages. Common issues:
- Wrong Account SID/Token → Check Twilio console
- "From number not verified" → Upgrade account or verify destination
- WhatsApp sandbox expired → Re-join with new code

