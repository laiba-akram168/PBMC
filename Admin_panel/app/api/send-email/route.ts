import { NextRequest, NextResponse } from 'next/server'
import sgMail from '@sendgrid/mail'

// Configure SendGrid
sgMail.setApiKey(process.env.SENDGRID_API_KEY || '')

// Email templates
const emailTemplates = {
  caretaker_approval: (data: { email: string; name: string }) => ({
    subject: 'Welcome to PBMC - Your Registration is Approved! ✅',
    html: `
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
            .emoji {
              font-size: 24px;
              margin-right: 5px;
            }
          </style>
        </head>
        <body>
          <div class="container">
            <div class="header">
              <div style="font-size: 48px; margin-bottom: 10px;">✅</div>
              <h1>Welcome to PBMC!</h1>
              <p class="header-subtitle">Your registration has been approved</p>
              <div class="success-badge">REGISTRATION APPROVED</div>
            </div>
            
            <div class="content">
              <p class="greeting">Hi ${data.name},</p>
              
              <p>Congratulations! 🎉 Your caretaker registration has been <span class="highlight">successfully approved</span> by our admin team.</p>
              
              <p>You are now ready to start offering your services and connecting with families in need of quality childcare.</p>
              
              <div class="feature-list">
                <ul>
                  <li><span class="emoji">✨</span> <strong>Complete Your Profile</strong> - Add photos and additional details about your experience</li>
                  <li><span class="emoji">📅</span> <strong>Manage Availability</strong> - Set your working hours and service schedules</li>
                  <li><span class="emoji">💰</span> <strong>Set Your Rates</strong> - Define service pricing and packages</li>
                  <li><span class="emoji">📱</span> <strong>Connect with Mothers</strong> - Start receiving booking requests</li>
                  <li><span class="emoji">⭐</span> <strong>Build Your Reputation</strong> - Earn positive reviews and ratings</li>
                </ul>
              </div>
              
              <p>To get started, log in to your account using your registered email and password.</p>
              
              <div class="button-container">
                <a href="https://pbmc-fd391.web.app" class="cta-button">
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
              
              <p><strong>Questions?</strong> Our support team is here to help! Contact us at support@pbmc.com</p>
              
              <p style="margin-top: 25px; color: #666;">Best regards,<br><strong>The PBMC Team</strong></p>
            </div>
            
            <div class="footer">
              <p>© 2025 Post Birth Mother Care (PBMC). All rights reserved.</p>
              <p>This is an automated email. Please do not reply directly to this message.</p>
            </div>
          </div>
        </body>
      </html>
    `,
  }),
  
  caretaker_rejection: (data: { email: string; name: string; rejectionReason: string }) => ({
    subject: 'Update on Your PBMC Caretaker Application',
    html: `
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
              <p>Hi ${data.name},</p>
              
              <p>Thank you for submitting your application to become a PBMC caretaker. We have carefully reviewed your application and unfortunately, we are unable to proceed at this time.</p>
              
              <div class="reason-box">
                <strong>Reason:</strong>
                <p>${data.rejectionReason}</p>
              </div>
              
              <p>We understand this may be disappointing, but this decision helps us maintain the highest standards of quality and safety for the families we serve.</p>
              
              <div class="next-steps">
                <strong>What You Can Do Next:</strong>
                <p style="margin: 8px 0;">
                  We encourage you to reapply after addressing the concerns mentioned above. You can contact our support team for guidance.
                </p>
              </div>
              
              <p><strong>Questions?</strong> Our support team is ready to help. Please don't hesitate to reach out at support@pbmc.com</p>
              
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
  }),
}

export async function POST(request: NextRequest) {
  try {
    const body = await request.json()
    const { email, name, type, rejectionReason } = body

    if (!email || !name || !type) {
      return NextResponse.json(
        { error: 'Missing required fields: email, name, type' },
        { status: 400 }
      )
    }

    // Validate SendGrid API key
    if (!process.env.SENDGRID_API_KEY) {
      console.error('❌ SendGrid API key not configured in environment variables')
      return NextResponse.json(
        { error: 'SendGrid API key not configured' },
        { status: 500 }
      )
    }

    if (!process.env.SENDGRID_FROM_EMAIL) {
      console.error('❌ SendGrid FROM email not configured in environment variables')
      return NextResponse.json(
        { error: 'SendGrid FROM email not configured' },
        { status: 500 }
      )
    }

    // Get template
    const template = emailTemplates[type as keyof typeof emailTemplates]
    if (!template) {
      return NextResponse.json(
        { error: `Email template "${type}" not found` },
        { status: 404 }
      )
    }

    // Generate email content
    const emailContent = template({
      email,
      name,
      rejectionReason: rejectionReason || '',
    } as any)

    console.log(`📧 Sending email to ${email} from ${process.env.SENDGRID_FROM_EMAIL} (type: ${type})`)

    // Send email via SendGrid
    try {
      await sgMail.send({
        to: email,
        from: process.env.SENDGRID_FROM_EMAIL,
        subject: emailContent.subject,
        html: emailContent.html,
      })

      console.log(`✅ Email sent successfully to ${email} (${type})`)
    } catch (sendGridError: any) {
      console.error(`❌ SendGrid Error: ${sendGridError.message}`)
      if (sendGridError.response) {
        console.error('SendGrid Response:', sendGridError.response.body)
      }
      throw sendGridError
    }

    return NextResponse.json({
      success: true,
      message: `Email sent successfully to ${email}`,
    })
  } catch (error: any) {
    console.error('Error sending email:', error)
    return NextResponse.json(
      { error: 'Failed to send email', details: error.message },
      { status: 500 }
    )
  }
}

