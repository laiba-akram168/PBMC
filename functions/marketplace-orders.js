/**
 * Firebase Cloud Functions for Marketplace Order Management
 * Handles order processing, notifications, and status updates
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

// Initialize Firebase Admin (if not already initialized)
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

/**
 * Trigger: Order Created
 * Sends notification when a new order is placed
 */
exports.onOrderCreated = functions.firestore
  .document('orders/{orderId}')
  .onCreate(async (snapshot, context) => {
    const order = snapshot.data();
    const orderId = context.params.orderId;

    console.log(`New order created: ${orderId}`);

    try {
      // Send notification to user
      await sendOrderNotification(order.userId, {
        title: 'Order Confirmed',
        body: `Your order #${orderId.substring(0, 8).toUpperCase()} has been placed successfully!`,
        data: {
          type: 'order_created',
          orderId: orderId,
        },
      });

      // Send notification to admin (you can customize this)
      // await notifyAdmins(order);

      console.log(`Notification sent for order: ${orderId}`);
    } catch (error) {
      console.error(`Error processing order ${orderId}:`, error);
    }
  });

/**
 * Trigger: Order Status Updated
 * Sends notification when order status changes
 */
exports.onOrderStatusChanged = functions.firestore
  .document('orders/{orderId}')
  .onUpdate(async (change, context) => {
    const orderBefore = change.before.data();
    const orderAfter = change.after.data();
    const orderId = context.params.orderId;

    // Check if status has changed
    if (orderBefore.status !== orderAfter.status) {
      console.log(
        `Order ${orderId} status changed from ${orderBefore.status} to ${orderAfter.status}`
      );

      try {
        // Get status message
        const statusMessage = getStatusMessage(orderAfter.status);

        // Send notification to user
        await sendOrderNotification(orderAfter.userId, {
          title: 'Order Update',
          body: `Order #${orderId.substring(0, 8).toUpperCase()}: ${statusMessage}`,
          data: {
            type: 'order_status_changed',
            orderId: orderId,
            status: orderAfter.status,
          },
        });

        console.log(`Status change notification sent for order: ${orderId}`);
      } catch (error) {
        console.error(`Error sending status notification for ${orderId}:`, error);
      }
    }
  });

/**
 * Callable Function: Update Order Status
 * Allows admins to update order status
 */
exports.updateOrderStatus = functions.https.onCall(async (data, context) => {
  // Verify admin authentication (customize based on your auth setup)
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { orderId, newStatus, notes } = data;

  if (!orderId || !newStatus) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'orderId and newStatus are required'
    );
  }

  try {
    const orderRef = db.collection('orders').doc(orderId);
    const orderDoc = await orderRef.get();

    if (!orderDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Order not found');
    }

    const order = orderDoc.data();
    const tracking = order.tracking || [];

    // Add new tracking entry
    tracking.push({
      status: newStatus,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      notes: notes || null,
    });

    // Update order
    await orderRef.update({
      status: newStatus,
      tracking: tracking,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, message: 'Order status updated successfully' };
  } catch (error) {
    console.error('Error updating order status:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Scheduled Function: Send Daily Order Summary to Admins
 * Runs every day at 9 AM
 */
exports.dailyOrderSummary = functions.pubsub
  .schedule('0 9 * * *')
  .timeZone('America/New_York')
  .onRun(async (context) => {
    console.log('Running daily order summary...');

    try {
      const yesterday = new Date();
      yesterday.setDate(yesterday.getDate() - 1);
      yesterday.setHours(0, 0, 0, 0);

      const today = new Date();
      today.setHours(0, 0, 0, 0);

      // Get yesterday's orders
      const ordersSnapshot = await db
        .collection('orders')
        .where('createdAt', '>=', admin.firestore.Timestamp.fromDate(yesterday))
        .where('createdAt', '<', admin.firestore.Timestamp.fromDate(today))
        .get();

      const totalOrders = ordersSnapshot.size;
      let totalRevenue = 0;

      ordersSnapshot.forEach((doc) => {
        const order = doc.data();
        totalRevenue += order.total || 0;
      });

      console.log(
        `Daily Summary - Orders: ${totalOrders}, Revenue: $${(totalRevenue / 100).toFixed(2)}`
      );

      // You can send this summary to admin email or dashboard
      // await sendAdminEmail(totalOrders, totalRevenue);

      return null;
    } catch (error) {
      console.error('Error generating daily summary:', error);
      return null;
    }
  });

/**
 * Callable Function: Get Order Statistics
 * Returns statistics about orders
 */
exports.getOrderStatistics = functions.https.onCall(async (data, context) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  try {
    const { startDate, endDate, userId } = data;
    let query = db.collection('orders');

    // Filter by user if provided
    if (userId) {
      query = query.where('userId', '==', userId);
    }

    // Filter by date range if provided
    if (startDate) {
      query = query.where(
        'createdAt',
        '>=',
        admin.firestore.Timestamp.fromDate(new Date(startDate))
      );
    }

    if (endDate) {
      query = query.where(
        'createdAt',
        '<=',
        admin.firestore.Timestamp.fromDate(new Date(endDate))
      );
    }

    const snapshot = await query.get();

    const stats = {
      totalOrders: snapshot.size,
      totalRevenue: 0,
      pendingOrders: 0,
      completedOrders: 0,
      cancelledOrders: 0,
    };

    snapshot.forEach((doc) => {
      const order = doc.data();
      stats.totalRevenue += order.total || 0;

      switch (order.status) {
        case 'pending':
          stats.pendingOrders++;
          break;
        case 'delivered':
          stats.completedOrders++;
          break;
        case 'cancelled':
          stats.cancelledOrders++;
          break;
      }
    });

    return stats;
  } catch (error) {
    console.error('Error getting order statistics:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Helper function to send notification to user
 */
async function sendOrderNotification(userId, notification) {
  try {
    // Get user's FCM tokens
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log(`User ${userId} not found`);
      return;
    }

    const userData = userDoc.data();
    const fcmTokens = userData.fcmTokens || [];

    if (fcmTokens.length === 0) {
      console.log(`No FCM tokens found for user ${userId}`);
      return;
    }

    // Send notification to all user's devices
    const message = {
      notification: {
        title: notification.title,
        body: notification.body,
      },
      data: notification.data || {},
    };

    const promises = fcmTokens.map((token) => {
      return admin
        .messaging()
        .send({ ...message, token: token })
        .catch((error) => {
          console.error(`Error sending to token ${token}:`, error);
          // Remove invalid tokens
          if (
            error.code === 'messaging/invalid-registration-token' ||
            error.code === 'messaging/registration-token-not-registered'
          ) {
            return db
              .collection('users')
              .doc(userId)
              .update({
                fcmTokens: admin.firestore.FieldValue.arrayRemove(token),
              });
          }
        });
    });

    await Promise.all(promises);
    console.log(`Notifications sent to ${fcmTokens.length} devices`);
  } catch (error) {
    console.error('Error sending notification:', error);
  }
}

/**
 * Helper function to get user-friendly status message
 */
function getStatusMessage(status) {
  const messages = {
    pending: 'Your order is pending confirmation',
    confirmed: 'Your order has been confirmed',
    processing: 'Your order is being processed',
    shipped: 'Your order has been shipped',
    delivered: 'Your order has been delivered',
    cancelled: 'Your order has been cancelled',
    refunded: 'Your order has been refunded',
  };

  return messages[status] || 'Order status updated';
}
