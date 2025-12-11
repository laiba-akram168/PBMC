import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import '../model/order_model.dart';
import 'product_service.dart';
import 'cart_service.dart';

/// Service for managing orders
class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ProductService _productService = ProductService();
  static const String _collectionName = 'orders';

  /// Place a new order
  Future<String> placeOrder({
    required CartService cart,
    required ShippingAddress shippingAddress,
    required String paymentMethod,
    String? paymentIntentId,
    String? notes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      if (cart.isEmpty) {
        throw Exception('Cart is empty');
      }

      // Create order items from cart
      final orderItems = cart.items.map((cartItem) {
        return OrderItem(
          productId: cartItem.product.id,
          productName: cartItem.product.name,
          productImage: cartItem.product.images.isNotEmpty
              ? cartItem.product.images.first
              : '',
          price: cartItem.product.price,
          quantity: cartItem.quantity,
          discount: cartItem.product.discount,
        );
      }).toList();

      // Create initial tracking
      final tracking = [
        OrderTracking(
          status: OrderStatus.pending,
          timestamp: DateTime.now(),
          notes: 'Order placed successfully',
        ),
      ];

      // Create order
      final order = Order(
        id: '',
        userId: user.uid,
        items: orderItems,
        subtotal: cart.subtotal,
        tax: cart.tax,
        shippingCost: cart.shippingCost,
        total: cart.total,
        status: OrderStatus.pending,
        shippingAddress: shippingAddress,
        paymentMethod: paymentMethod,
        paymentIntentId: paymentIntentId,
        tracking: tracking,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        notes: notes,
      );

      // Save order to Firestore
      final docRef = await _firestore
          .collection(_collectionName)
          .add(order.toFirestore());

      // Decrease product stock
      for (var item in orderItems) {
        await _productService.decreaseStock(item.productId, item.quantity);
      }

      // Clear cart after successful order
      cart.clear();

      return docRef.id;
    } catch (e) {
      print('Error placing order: $e');
      rethrow;
    }
  }

  /// Get user orders
  Stream<List<Order>> getUserOrders() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Order.fromFirestore(doc)).toList(),
        );
  }

  /// Get all orders (admin only)
  Stream<List<Order>> getAllOrders() {
    return _firestore
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Order.fromFirestore(doc)).toList(),
        );
  }

  /// Get order by ID
  Future<Order?> getOrderById(String orderId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(orderId)
          .get();
      if (doc.exists) {
        return Order.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting order: $e');
      return null;
    }
  }

  /// Update order status
  Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? notes,
  }) async {
    try {
      final orderDoc = await _firestore
          .collection(_collectionName)
          .doc(orderId)
          .get();

      if (!orderDoc.exists) {
        throw Exception('Order not found');
      }

      final order = Order.fromFirestore(orderDoc);

      // Add new tracking entry
      final updatedTracking = List<OrderTracking>.from(order.tracking)
        ..add(
          OrderTracking(
            status: newStatus,
            timestamp: DateTime.now(),
            notes: notes,
          ),
        );

      // Update order
      await _firestore.collection(_collectionName).doc(orderId).update({
        'status': newStatus.name,
        'tracking': updatedTracking.map((t) => t.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating order status: $e');
      rethrow;
    }
  }

  /// Cancel order
  Future<void> cancelOrder(String orderId, {String? reason}) async {
    try {
      final orderDoc = await _firestore
          .collection(_collectionName)
          .doc(orderId)
          .get();

      if (!orderDoc.exists) {
        throw Exception('Order not found');
      }

      final order = Order.fromFirestore(orderDoc);

      // Check if order can be cancelled
      if (!order.canCancel) {
        throw Exception('Order cannot be cancelled at this stage');
      }

      // Restore product stock
      for (var item in order.items) {
        final product = await _productService.getProductById(item.productId);
        if (product != null) {
          await _productService.updateStock(
            item.productId,
            (product.stock + item.quantity).toInt(),
          );
        }
      }

      // Update order status to cancelled
      await updateOrderStatus(
        orderId: orderId,
        newStatus: OrderStatus.cancelled,
        notes: reason ?? 'Order cancelled by user',
      );
    } catch (e) {
      print('Error cancelling order: $e');
      rethrow;
    }
  }

  /// Get orders by status
  Stream<List<Order>> getOrdersByStatus(OrderStatus status) {
    return _firestore
        .collection(_collectionName)
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Order.fromFirestore(doc)).toList(),
        );
  }

  /// Get order statistics
  Future<Map<String, dynamic>> getOrderStatistics({String? userId}) async {
    try {
      Query query = _firestore.collection(_collectionName);

      if (userId != null) {
        query = query.where('userId', isEqualTo: userId);
      }

      final snapshot = await query.get();
      final orders = snapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();

      double totalRevenue = 0;
      int totalOrders = orders.length;
      int pendingOrders = 0;
      int completedOrders = 0;
      int cancelledOrders = 0;

      for (var order in orders) {
        totalRevenue += order.total;

        switch (order.status) {
          case OrderStatus.pending:
            pendingOrders++;
            break;
          case OrderStatus.delivered:
            completedOrders++;
            break;
          case OrderStatus.cancelled:
            cancelledOrders++;
            break;
          default:
            break;
        }
      }

      return {
        'totalRevenue': totalRevenue,
        'totalOrders': totalOrders,
        'pendingOrders': pendingOrders,
        'completedOrders': completedOrders,
        'cancelledOrders': cancelledOrders,
        'averageOrderValue': totalOrders > 0 ? totalRevenue / totalOrders : 0,
      };
    } catch (e) {
      print('Error getting order statistics: $e');
      return {};
    }
  }
}
