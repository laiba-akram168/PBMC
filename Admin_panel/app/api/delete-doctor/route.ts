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
    const { uid } = await request.json();

    if (!uid) {
      return NextResponse.json(
        { error: 'UID is required' },
        { status: 400 }
      );
    }

    // Delete user from Firebase Authentication
    try {
      await admin.auth().deleteUser(uid);
      console.log(`✅ Successfully deleted user ${uid} from Firebase Auth`);
      
      return NextResponse.json({
        success: true,
        message: 'Doctor deleted successfully from Firebase Auth',
      });
    } catch (authError: any) {
      // If user doesn't exist in Auth, that's okay - they may not have verified yet
      if (authError.code === 'auth/user-not-found') {
        console.log(`ℹ️ User ${uid} not found in Firebase Auth (may not have verified yet)`);
        return NextResponse.json({
          success: true,
          message: 'User not found in Firebase Auth (likely not verified yet)',
        });
      }
      
      throw authError;
    }

  } catch (error: any) {
    console.error('❌ Error deleting doctor:', error);
    return NextResponse.json(
      { 
        error: 'Failed to delete doctor from Firebase Auth',
        details: error.message 
      },
      { status: 500 }
    );
  }
}
