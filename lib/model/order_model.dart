import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum representing order status
enum OrderStatus {
  pending,
  confirmed,
  processing,
  shipped,
  delivered,
  cancelled,
  refunded;

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
      case OrderStatus.refunded:
        return 'Refunded';
    }
  }

  static OrderStatus fromString(String status) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == status.toLowerCase(),
      orElse: () => OrderStatus.pending,
    );
  }
}

/// Model representing an item in an order
class OrderItem {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;
  final double discount;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    this.discount = 0.0,
  });

  /// Calculate item subtotal
  double get subtotal {
    final discountedPrice = price * (1 - discount / 100);
    return discountedPrice * quantity;
  }

  /// Format subtotal as currency string
  String get formattedSubtotal {
    return '\$${(subtotal / 100).toStringAsFixed(2)}';
  }

  /// Convert from map
  factory OrderItem.fromMap(Map<String, dynamic> data) {
    return OrderItem(
      productId: data['productId'] ?? '',
      productName: data['productName'] ?? '',
      productImage: data['productImage'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      discount: (data['discount'] ?? 0.0).toDouble(),
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'quantity': quantity,
      'discount': discount,
    };
  }
}

/// Model representing shipping address
class ShippingAddress {
  final String fullName;
  final String phoneNumber;
  final String addressLine1;
  final String addressLine2;
  final String city;
  final String state;
  final String zipCode;
  final String country;

  ShippingAddress({
    required this.fullName,
    required this.phoneNumber,
    required this.addressLine1,
    this.addressLine2 = '',
    required this.city,
    required this.state,
    required this.zipCode,
    this.country = 'USA',
  });

  /// Get full address as string
  String get fullAddress {
    final parts = [
      addressLine1,
      if (addressLine2.isNotEmpty) addressLine2,
      city,
      state,
      zipCode,
      country,
    ];
    return parts.join(', ');
  }

  /// Convert from map
  factory ShippingAddress.fromMap(Map<String, dynamic> data) {
    return ShippingAddress(
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      addressLine1: data['addressLine1'] ?? '',
      addressLine2: data['addressLine2'] ?? '',
      city: data['city'] ?? '',
      state: data['state'] ?? '',
      zipCode: data['zipCode'] ?? '',
      country: data['country'] ?? 'USA',
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'addressLine1': addressLine1,
      'addressLine2': addressLine2,
      'city': city,
      'state': state,
      'zipCode': zipCode,
      'country': country,
    };
  }
}

/// Model representing order tracking info
class OrderTracking {
  final OrderStatus status;
  final DateTime timestamp;
  final String? notes;

  OrderTracking({required this.status, required this.timestamp, this.notes});

  /// Convert from map
  factory OrderTracking.fromMap(Map<String, dynamic> data) {
    return OrderTracking(
      status: OrderStatus.fromString(data['status'] ?? 'pending'),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      notes: data['notes'],
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'status': status.name,
      'timestamp': Timestamp.fromDate(timestamp),
      'notes': notes,
    };
  }
}

/// Model representing a customer order
class Order {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final double subtotal;
  final double tax;
  final double shippingCost;
  final double total;
  final OrderStatus status;
  final ShippingAddress shippingAddress;
  final String paymentMethod;
  final String? paymentIntentId;
  final List<OrderTracking> tracking;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? notes;

  Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.shippingCost,
    required this.total,
    required this.status,
    required this.shippingAddress,
    required this.paymentMethod,
    this.paymentIntentId,
    required this.tracking,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
  });

  /// Get order number (formatted ID)
  String get orderNumber {
    return 'ORD-${id.substring(0, 8).toUpperCase()}';
  }

  /// Format total as currency string
  String get formattedTotal {
    return '\$${(total / 100).toStringAsFixed(2)}';
  }

  /// Format subtotal as currency string
  String get formattedSubtotal {
    return '\$${(subtotal / 100).toStringAsFixed(2)}';
  }

  /// Get current tracking status
  OrderTracking? get currentTracking {
    if (tracking.isEmpty) return null;
    return tracking.last;
  }

  /// Check if order is cancellable
  bool get canCancel {
    return status == OrderStatus.pending || status == OrderStatus.confirmed;
  }

  /// Convert from Firestore document
  factory Order.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Order(
      id: doc.id,
      userId: data['userId'] ?? '',
      items:
          (data['items'] as List?)
              ?.map((item) => OrderItem.fromMap(item as Map<String, dynamic>))
              .toList() ??
          [],
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      tax: (data['tax'] ?? 0).toDouble(),
      shippingCost: (data['shippingCost'] ?? 0).toDouble(),
      total: (data['total'] ?? 0).toDouble(),
      status: OrderStatus.fromString(data['status'] ?? 'pending'),
      shippingAddress: ShippingAddress.fromMap(
        data['shippingAddress'] as Map<String, dynamic>? ?? {},
      ),
      paymentMethod: data['paymentMethod'] ?? '',
      paymentIntentId: data['paymentIntentId'],
      tracking:
          (data['tracking'] as List?)
              ?.map((t) => OrderTracking.fromMap(t as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: data['notes'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'items': items.map((item) => item.toMap()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'shippingCost': shippingCost,
      'total': total,
      'status': status.name,
      'shippingAddress': shippingAddress.toMap(),
      'paymentMethod': paymentMethod,
      'paymentIntentId': paymentIntentId,
      'tracking': tracking.map((t) => t.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'notes': notes,
    };
  }
}
