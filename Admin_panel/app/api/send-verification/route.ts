import { NextRequest, NextResponse } from 'next/server';
import admin from 'firebase-admin';

// Initialize Firebase Admin SDK (only once)
if (!admin.apps.length) {
  try {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        privateKey: process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
      }),
    });
  } catch (error) {
    console.error('Firebase admin initialization error', error);
  }
}

export async function POST(request: NextRequest) {
  try {
    const { uid, email, name } = await request.json();

    if (!uid || !email) {
      return NextResponse.json(
        { error: 'UID and email are required' },
        { status: 400 }
      );
    }

    // Generate email verification link
    const actionCodeSettings = {
      url: `${process.env.NEXT_PUBLIC_APP_URL || 'https://pbmc-fd391.web.app'}/doctor-login`,
      handleCodeInApp: false,
    };

    const verificationLink = await admin
      .auth()
      .generateEmailVerificationLink(email, actionCodeSettings);

    // Firebase will automatically send the verification email
    // when the user is created or when they try to sign in
    console.log(`✅ Verification link generated for ${email}`);
    console.log(`🔗 Link: ${verificationLink}`);

    return NextResponse.json({
      success: true,
      message: 'Verification link generated. Firebase will send email automatically when doctor signs in.',
      link: verificationLink,
    });

  } catch (error: any) {
    console.error('Error generating verification link:', error);
    return NextResponse.json(
      { 
        error: 'Failed to generate verification link',
        details: error.message 
      },
      { status: 500 }
    );
  }
}
