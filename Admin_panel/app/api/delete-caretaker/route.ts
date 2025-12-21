import { NextRequest, NextResponse } from 'next/server'
import * as admin from 'firebase-admin'

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(
      JSON.parse(process.env.FIREBASE_ADMIN_SDK || '{}')
    ),
  })
}

export async function DELETE(request: NextRequest) {
  try {
    const { caretakerId } = await request.json()

    if (!caretakerId) {
      return NextResponse.json(
        { error: 'Caretaker ID is required' },
        { status: 400 }
      )
    }

    const db = admin.firestore()
    const auth = admin.auth()

    // Start batch operations
    const batch = db.batch()

    // Delete from caretaker_registration
    const caretakerRef = db.collection('caretaker_registration').doc(caretakerId)
    batch.delete(caretakerRef)

    // Delete from caretaker_verification_pending if exists
    const pendingRef = db.collection('caretaker_verification_pending').doc(caretakerId)
    batch.delete(pendingRef)

    // Find and delete all bookings for this caretaker
    const bookingsSnapshot = await db
      .collection('caretaker_bookings')
      .where('caretakerUid', '==', caretakerId)
      .get()

    bookingsSnapshot.forEach((doc) => {
      batch.delete(doc.ref)
    })

    // Commit all deletions
    await batch.commit()

    // Delete the authentication user
    try {
      await auth.deleteUser(caretakerId)
    } catch (authError) {
      console.warn(`User ${caretakerId} might not exist in Auth:`, authError)
    }

    return NextResponse.json({
      success: true,
      message: `Caretaker ${caretakerId} and ${bookingsSnapshot.size} associated bookings deleted successfully`,
      deletedBookingsCount: bookingsSnapshot.size,
    })
  } catch (error) {
    console.error('Error deleting caretaker:', error)
    return NextResponse.json(
      {
        error: 'Failed to delete caretaker',
        details: error instanceof Error ? error.message : String(error),
      },
      { status: 500 }
    )
  }
}
