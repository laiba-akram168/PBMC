import 'package:cloud_firestore/cloud_firestore.dart';

/// Product model matching Admin Panel Firestore structure
class Product {
  final String id;
  final String name;
  final String description;
  final String category;
  final String? categoryId;
  final String vendor;
  final String? vendorId;
  final double price;
  final double? compareAtPrice;
  final int stock;
  final int lowStockThreshold;
  final int sales;
  final int views;
  final double rating;
  final int reviewCount;
  final String status;
  final String? imageUrl;
  final List<String> images;
  final List<String> tags;
  final String? sku;
  final double? weight;
  final Map<String, dynamic>? dimensions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.categoryId,
    required this.vendor,
    this.vendorId,
    required this.price,
    this.compareAtPrice,
    required this.stock,
    this.lowStockThreshold = 10,
    this.sales = 0,
    this.views = 0,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.status = 'active',
    this.imageUrl,
    this.images = const [],
    this.tags = const [],
    this.sku,
    this.weight,
    this.dimensions,
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final imagesList = List<String>.from(data['images'] ?? []);

    // Use imageUrl if available, otherwise use first image from images array
    final primaryImage = data['imageUrl'] ?? (imagesList.isNotEmpty ? imagesList.first : null);

    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      categoryId: data['categoryId'],
      vendor: data['vendor'] ?? '',
      vendorId: data['vendorId'],
      price: (data['price'] ?? 0).toDouble(),
      compareAtPrice: data['compareAtPrice'] != null
          ? (data['compareAtPrice'] as num).toDouble()
          : null,
      stock: data['stock'] ?? 0,
      lowStockThreshold: data['lowStockThreshold'] ?? 10,
      sales: data['sales'] ?? 0,
      views: data['views'] ?? 0,
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      status: data['status'] ?? 'active',
      imageUrl: primaryImage,
      images: imagesList,
      tags: List<String>.from(data['tags'] ?? []),
      sku: data['sku'],
      weight: data['weight'] != null
          ? (data['weight'] as num).toDouble()
          : null,
      dimensions: data['dimensions'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'categoryId': categoryId,
      'vendor': vendor,
      'vendorId': vendorId,
      'price': price,
      'compareAtPrice': compareAtPrice,
      'stock': stock,
      'lowStockThreshold': lowStockThreshold,
      'sales': sales,
      'views': views,
      'rating': rating,
      'reviewCount': reviewCount,
      'status': status,
      'imageUrl': imageUrl,
      'images': images,
      'tags': tags,
      'sku': sku,
      'weight': weight,
      'dimensions': dimensions,
    };
  }

  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;

  double get discountPercentage {
    if (!hasDiscount) return 0;
    return ((compareAtPrice! - price) / compareAtPrice!) * 100;
  }

  bool get isLowStock => stock <= lowStockThreshold && stock > 0;

  bool get isOutOfStock => stock == 0;

  bool get isAvailable => status == 'active' && stock > 0;
}

/// Category model
class Category {
  final String id;
  final String name;
  final String? description;
  final String slug;
  final String? icon;
  final String? imageUrl;
  final int productCount;
  final String status;
  final int order;

  Category({
    required this.id,
    required this.name,
    this.description,
    required this.slug,
    this.icon,
    this.imageUrl,
    this.productCount = 0,
    this.status = 'active',
    this.order = 0,
  });

  factory Category.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Category(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'],
      slug: data['slug'] ?? '',
      icon: data['icon'],
      imageUrl: data['imageUrl'],
      productCount: data['productCount'] ?? 0,
      status: data['status'] ?? 'active',
      order: data['order'] ?? 0,
    );
  }
}

/// Order Product Item
class OrderProduct {
  final String productId;
  final String productName;
  final String? productImage;
  final int quantity;
  final double price;
  final double total;

  OrderProduct({
    required this.productId,
    required this.productName,
    this.productImage,
    required this.quantity,
    required this.price,
    required this.total,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'quantity': quantity,
      'price': price,
      'total': total,
    };
  }

  factory OrderProduct.fromMap(Map<String, dynamic> map) {
    return OrderProduct(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productImage: map['productImage'],
      quantity: map['quantity'] ?? 1,
      price: (map['price'] ?? 0).toDouble(),
      total: (map['total'] ?? 0).toDouble(),
    );
  }
}

/// Shipping Address
class Address {
  final String fullName;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String city;
  final String state;
  final String postalCode;
  final String country;

  Address({
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
  });

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'phone': phone,
      'addressLine1': addressLine1,
      'addressLine2': addressLine2,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'country': country,
    };
  }

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      fullName: map['fullName'] ?? '',
      phone: map['phone'] ?? '',
      addressLine1: map['addressLine1'] ?? '',
      addressLine2: map['addressLine2'],
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      postalCode: map['postalCode'] ?? '',
      country: map['country'] ?? '',
    );
  }
}

/// Order model
class Order {
  final String id;
  final String orderId;
  final String customer;
  final String customerId;
  final String customerEmail;
  final String? customerPhone;
  final List<OrderProduct> products;
  final double subtotal;
  final double discount;
  final double tax;
  final double shippingCost;
  final double total;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final Address shippingAddress;
  final Address? billingAddress;
  final String? trackingNumber;
  final String? notes;
  final String? adminNotes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  Order({
    required this.id,
    required this.orderId,
    required this.customer,
    required this.customerId,
    required this.customerEmail,
    this.customerPhone,
    required this.products,
    required this.subtotal,
    this.discount = 0,
    required this.tax,
    required this.shippingCost,
    required this.total,
    this.status = 'pending',
    this.paymentStatus = 'pending',
    this.paymentMethod,
    required this.shippingAddress,
    this.billingAddress,
    this.trackingNumber,
    this.notes,
    this.adminNotes,
    this.createdAt,
    this.updatedAt,
    this.deliveredAt,
    this.cancelledAt,
  });

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Order(
      id: doc.id,
      orderId: data['orderId'] ?? '',
      customer: data['customer'] ?? '',
      customerId: data['customerId'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      customerPhone: data['customerPhone'],
      products:
          (data['products'] as List<dynamic>?)
              ?.map((p) => OrderProduct.fromMap(p as Map<String, dynamic>))
              .toList() ??
          [],
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      tax: (data['tax'] ?? 0).toDouble(),
      shippingCost: (data['shippingCost'] ?? 0).toDouble(),
      total: (data['total'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      paymentMethod: data['paymentMethod'],
      shippingAddress: Address.fromMap(data['shippingAddress'] ?? {}),
      billingAddress: data['billingAddress'] != null
          ? Address.fromMap(data['billingAddress'])
          : null,
      trackingNumber: data['trackingNumber'],
      notes: data['notes'],
      adminNotes: data['adminNotes'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      deliveredAt: data['deliveredAt'] != null
          ? (data['deliveredAt'] as Timestamp).toDate()
          : null,
      cancelledAt: data['cancelledAt'] != null
          ? (data['cancelledAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'customer': customer,
      'customerId': customerId,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'products': products.map((p) => p.toMap()).toList(),
      'subtotal': subtotal,
      'discount': discount,
      'tax': tax,
      'shippingCost': shippingCost,
      'total': total,
      'status': status,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'shippingAddress': shippingAddress.toMap(),
      'billingAddress': billingAddress?.toMap(),
      'trackingNumber': trackingNumber,
      'notes': notes,
      'adminNotes': adminNotes,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'processing':
        return 'Processing';
      case 'confirmed':
        return 'Confirmed';
      case 'shipped':
        return 'Shipped';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      case 'refunded':
        return 'Refunded';
      default:
        return status;
    }
  }
}

/// Cart Item model
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get total => product.price * quantity;

  Map<String, dynamic> toMap() {
    return {'product': product.toMap(), 'quantity': quantity};
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product(
        id: map['product']['id'] ?? '',
        name: map['product']['name'] ?? '',
        description: map['product']['description'] ?? '',
        category: map['product']['category'] ?? '',
        vendor: map['product']['vendor'] ?? '',
        price: (map['product']['price'] ?? 0).toDouble(),
        stock: map['product']['stock'] ?? 0,
        imageUrl: map['product']['imageUrl'],
        images: List<String>.from(map['product']['images'] ?? []),
      ),
      quantity: map['quantity'] ?? 1,
    );
  }
}
