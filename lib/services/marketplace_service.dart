import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_auth/firebase_auth.dart';
import '../model/marketplace_models.dart';
import '../data/marketplace_seed_data.dart';

class MarketplaceService {
  final firestore.FirebaseFirestore _firestore =
      firestore.FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<List<Category>> getCategories() {
    return _firestore
        .collection('Categories')
        .where('status', isEqualTo: 'active')
        .orderBy('order', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Category.fromFirestore(doc)).toList(),
        );
  }

  Future<Category?> getCategoryById(String categoryId) async {
    try {
      final doc = await _firestore
          .collection('Categories')
          .doc(categoryId)
          .get();
      return doc.exists ? Category.fromFirestore(doc) : null;
    } catch (e) {
      print('Error getting category: $e');
      return null;
    }
  }

  Stream<List<Product>> getProducts({String? categoryId, String? searchQuery}) {
    firestore.Query query = _firestore
        .collection('Products')
        .where('status', isEqualTo: 'active');

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }

    return query.snapshots().map((snapshot) {
      var products = snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .where((product) => product.stock > 0) // Filter stock in memory
          .toList();

      if (searchQuery != null && searchQuery.isNotEmpty) {
        final lowerQuery = searchQuery.toLowerCase();
        products = products.where((product) {
          return product.name.toLowerCase().contains(lowerQuery) ||
              product.description.toLowerCase().contains(lowerQuery) ||
              product.category.toLowerCase().contains(lowerQuery) ||
              product.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
        }).toList();
      }

      return products;
    });
  }

  /// Get all products
  Stream<List<Product>> getAllProducts() {
    return _firestore
        .collection('Products')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Product.fromFirestore(doc))
              .where((product) => product.stock > 0)
              .toList();
        });
  }

  /// Get products by category
  Stream<List<Product>> getProductsByCategory(String categoryId) {
    return _firestore
        .collection('Products')
        .where('status', isEqualTo: 'active')
        .where('category', isEqualTo: categoryId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Product.fromFirestore(doc))
              .where((product) => product.stock > 0)
              .toList();
        });
  }

  Stream<List<Product>> getFeaturedProducts({int limit = 10}) {
    return _firestore
        .collection('Products')
        .where('status', isEqualTo: 'active')
        .orderBy('sales', descending: true)
        .limit(limit * 2) // Fetch extra to account for out-of-stock filtering
        .snapshots()
        .map((snapshot) {
          final products = snapshot.docs
              .map((doc) => Product.fromFirestore(doc))
              .where((product) => product.stock > 0) // Filter in memory
              .take(limit)
              .toList();
          return products;
        });
  }

  Stream<List<Product>> getNewArrivals({int limit = 10}) {
    return _firestore
        .collection('Products')
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .limit(limit * 2) // Fetch extra to account for out-of-stock filtering
        .snapshots()
        .map((snapshot) {
          final products = snapshot.docs
              .map((doc) => Product.fromFirestore(doc))
              .where((product) => product.stock > 0) // Filter in memory
              .take(limit)
              .toList();
          return products;
        });
  }

  /// Get product by ID
  Future<Product?> getProductById(String productId) async {
    try {
      final doc = await _firestore.collection('Products').doc(productId).get();

      if (doc.exists) {
        // Increment view count
        _firestore.collection('Products').doc(productId).update({
          'views': firestore.FieldValue.increment(1),
        });

        return Product.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting product: $e');
      return null;
    }
  }

  /// Get related products by category
  Stream<List<Product>> getRelatedProducts(
    String categoryId,
    String excludeProductId, {
    int limit = 6,
  }) {
    return _firestore
        .collection('Products')
        .where('categoryId', isEqualTo: categoryId)
        .where('status', isEqualTo: 'active')
        .where('stock', isGreaterThan: 0)
        .limit(limit + 1)
        .snapshots()
        .map((snapshot) {
          final products = snapshot.docs
              .map((doc) => Product.fromFirestore(doc))
              .where((p) => p.id != excludeProductId)
              .toList();

          return products.take(limit).toList();
        });
  }

  // ============== CART ==============

  /// Get user's cart
  Stream<List<CartItem>> getCart() {
    final userId = currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore.collection('Carts').doc(userId).snapshots().map((doc) {
      if (!doc.exists) return [];

      final data = doc.data();
      final items = data?['items'] as List<dynamic>? ?? [];

      return items
          .map((item) => CartItem.fromMap(item as Map<String, dynamic>))
          .toList();
    });
  }

  /// Add item to cart
  Future<void> addToCart(Product product, {int quantity = 1}) async {
    final userId = currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    final cartRef = _firestore.collection('Carts').doc(userId);
    final doc = await cartRef.get();

    List<Map<String, dynamic>> items = [];

    if (doc.exists) {
      final data = doc.data();
      items = List<Map<String, dynamic>>.from(data?['items'] ?? []);
    }

    // Check if product already in cart
    final existingIndex = items.indexWhere(
      (item) => item['product']['id'] == product.id,
    );

    if (existingIndex != -1) {
      // Update quantity
      items[existingIndex]['quantity'] =
          (items[existingIndex]['quantity'] ?? 0) + quantity;
    } else {
      // Add new item
      items.add(CartItem(product: product, quantity: quantity).toMap());
    }

    await cartRef.set({
      'items': items,
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  /// Update cart item quantity
  Future<void> updateCartItemQuantity(String productId, int quantity) async {
    final userId = currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    final cartRef = _firestore.collection('Carts').doc(userId);
    final doc = await cartRef.get();

    if (!doc.exists) return;

    final data = doc.data();
    List<Map<String, dynamic>> items = List<Map<String, dynamic>>.from(
      data?['items'] ?? [],
    );

    if (quantity <= 0) {
      // Remove item
      items.removeWhere((item) => item['product']['id'] == productId);
    } else {
      // Update quantity
      final index = items.indexWhere(
        (item) => item['product']['id'] == productId,
      );
      if (index != -1) {
        items[index]['quantity'] = quantity;
      }
    }

    await cartRef.set({
      'items': items,
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  /// Remove item from cart
  Future<void> removeFromCart(String productId) async {
    await updateCartItemQuantity(productId, 0);
  }

  /// Clear cart
  Future<void> clearCart() async {
    final userId = currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    await _firestore.collection('Carts').doc(userId).delete();
  }

  /// Get cart total
  Future<double> getCartTotal() async {
    final userId = currentUser?.uid;
    if (userId == null) return 0;

    final doc = await _firestore.collection('Carts').doc(userId).get();
    if (!doc.exists) return 0;

    final data = doc.data();
    final items = List<Map<String, dynamic>>.from(data?['items'] ?? []);

    double total = 0;
    for (var item in items) {
      final price = (item['product']['price'] ?? 0).toDouble();
      final quantity = item['quantity'] ?? 0;
      total += price * quantity;
    }

    return total;
  }

  // ============== ORDERS ==============

  /// Create new order
  Future<String> createOrder({
    required List<CartItem> cartItems,
    required Address shippingAddress,
    String? notes,
    String? paymentMethod,
  }) async {
    final userId = currentUser?.uid;
    final userEmail = currentUser?.email;

    if (userId == null || userEmail == null) {
      throw Exception('User not logged in');
    }

    // Get user name - try multiple collection names
    String userName = 'Customer';
    try {
      // Try 'users' collection first (lowercase)
      var userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        userName =
            userDoc.data()?['name'] ??
            userDoc.data()?['displayName'] ??
            userDoc.data()?['firstName'] ??
            'Customer';
      } else {
        // Try 'Users' collection (capitalized)
        userDoc = await _firestore.collection('Users').doc(userId).get();
        if (userDoc.exists) {
          userName =
              userDoc.data()?['name'] ??
              userDoc.data()?['displayName'] ??
              userDoc.data()?['firstName'] ??
              'Customer';
        }
      }
    } catch (e) {
      print('Error fetching user name: $e');
      // Use email as fallback
      userName = userEmail.split('@')[0];
    }

    // Generate order ID
    final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    // Calculate totals
    final subtotal = cartItems.fold<double>(0, (sum, item) => sum + item.total);
    const taxRate = 0.08; // 8% tax
    final tax = subtotal * taxRate;
    const shippingCost = 150.0; // Fixed shipping cost in PKR
    final total = subtotal + tax + shippingCost;

    // Prepare order products
    final orderProducts = cartItems.map((item) {
      return OrderProduct(
        productId: item.product.id,
        productName: item.product.name,
        productImage: item.product.imageUrl,
        quantity: item.quantity,
        price: item.product.price,
        total: item.total,
      );
    }).toList();

    // Create order
    final order = Order(
      id: '',
      orderId: orderId,
      customer: userName,
      customerId: userId,
      customerEmail: userEmail,
      customerPhone: shippingAddress.phone,
      products: orderProducts,
      subtotal: subtotal,
      discount: 0,
      tax: tax,
      shippingCost: shippingCost,
      total: total,
      status: 'pending',
      paymentStatus: 'pending',
      paymentMethod: paymentMethod,
      shippingAddress: shippingAddress,
      notes: notes,
    );

    await _firestore.collection('Orders').add(order.toMap());

    // Send order confirmation notification
    await _sendOrderNotification(order);

    // Update product stock and sales - with error handling
    for (var item in cartItems) {
      try {
        // Check if product document exists
        final productDoc = await _firestore
            .collection('Products')
            .doc(item.product.id)
            .get();

        if (productDoc.exists) {
          await _firestore.collection('Products').doc(item.product.id).update({
            'stock': firestore.FieldValue.increment(-item.quantity),
            'sales': firestore.FieldValue.increment(item.quantity),
          });
        } else {
          print(
            'Warning: Product ${item.product.id} not found, skipping stock update',
          );
        }
      } catch (e) {
        print('Error updating product ${item.product.id}: $e');
        // Continue with other products even if one fails
      }
    }

    // Clear cart
    await clearCart();

    return orderId;
  }

  Stream<List<Order>> getUserOrders() {
    final userId = currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore
        .collection('Orders')
        .where('customerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Order.fromFirestore(doc)).toList(),
        );
  }

  Future<Order?> getOrderById(String orderId) async {
    try {
      final snapshot = await _firestore
          .collection('Orders')
          .where('orderId', isEqualTo: orderId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return Order.fromFirestore(snapshot.docs.first);
    } catch (e) {
      print('Error getting order: $e');
      return null;
    }
  }

  Stream<Order?> trackOrder(String orderId) {
    return _firestore
        .collection('Orders')
        .where('orderId', isEqualTo: orderId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return Order.fromFirestore(snapshot.docs.first);
        });
  }

  Future<void> cancelOrder(String orderDocId) async {
    await _firestore.collection('Orders').doc(orderDocId).update({
      'status': 'cancelled',
      'cancelledAt': firestore.FieldValue.serverTimestamp(),
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Product>> getWishlist() {
    final userId = currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore.collection('Wishlists').doc(userId).snapshots().asyncMap((
      doc,
    ) async {
      if (!doc.exists) return [];

      final data = doc.data();
      final productIds = List<String>.from(data?['productIds'] ?? []);

      if (productIds.isEmpty) return [];

      final products = <Product>[];
      for (var id in productIds) {
        final product = await getProductById(id);
        if (product != null) products.add(product);
      }

      return products;
    });
  }

  Future<void> addToWishlist(String productId) async {
    final userId = currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    await _firestore.collection('Wishlists').doc(userId).set({
      'productIds': firestore.FieldValue.arrayUnion([productId]),
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
  }

  Future<void> removeFromWishlist(String productId) async {
    final userId = currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    await _firestore.collection('Wishlists').doc(userId).update({
      'productIds': firestore.FieldValue.arrayRemove([productId]),
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  Future<bool> isInWishlist(String productId) async {
    final userId = currentUser?.uid;
    if (userId == null) return false;

    final doc = await _firestore.collection('Wishlists').doc(userId).get();
    if (!doc.exists) return false;

    final data = doc.data();
    final productIds = List<String>.from(data?['productIds'] ?? []);

    return productIds.contains(productId);
  }

  // ============== NOTIFICATIONS ==============

  /// Send order confirmation notification (Email & SMS via Firestore trigger)
  Future<void> _sendOrderNotification(Order order) async {
    try {
      // Create a notification document that will be picked up by a background worker
      await _firestore.collection('notifications_queue').add({
        'type': 'order_placed',
        'orderId': order.orderId,
        'customerEmail': order.customerEmail,
        'customerPhone': order.customerPhone,
        'customerName': order.customer,
        'orderTotal': order.total,
        'orderDetails': {
          'orderId': order.orderId,
          'products': order.products
              .map(
                (p) => {
                  'name': p.productName,
                  'quantity': p.quantity,
                  'price': p.price,
                  'total': p.total,
                },
              )
              .toList(),
          'subtotal': order.subtotal,
          'tax': order.tax,
          'shippingCost': order.shippingCost,
          'total': order.total,
          'shippingAddress': {
            'fullName': order.shippingAddress.fullName,
            'phone': order.shippingAddress.phone,
            'addressLine1': order.shippingAddress.addressLine1,
            'addressLine2': order.shippingAddress.addressLine2,
            'city': order.shippingAddress.city,
            'state': order.shippingAddress.state,
            'postalCode': order.shippingAddress.postalCode,
            'country': order.shippingAddress.country,
          },
          'paymentMethod': order.paymentMethod,
        },
        'status': 'pending',
        'createdAt': firestore.FieldValue.serverTimestamp(),
      });

      print('Order notification queued for ${order.orderId}');
    } catch (e) {
      print('Error queueing order notification: $e');
      // Don't throw - notification failure shouldn't fail the order
    }
  }

  /// Seed the marketplace with organic postpartum healing products
  /// Returns a map with status and counts
  Future<Map<String, dynamic>> seedOrganicPostpartumProducts() async {
    try {
      print('🌱 Starting marketplace seeding...');

      // Import seed data
      final seedProducts = await _getSeedProducts();

      int categoriesCreated = 0;
      int productsCreated = 0;
      int errors = 0;

      // Create categories first
      final categories = [
        {
          'name': 'Vitamins & Supplements',
          'description':
              'Essential vitamins and supplements for postpartum recovery and nutrition',
          'icon': '💊',
          'order': 1,
          'status': 'active',
          'createdAt': firestore.FieldValue.serverTimestamp(),
        },
        {
          'name': 'Lactation Support',
          'description':
              'Natural products to support healthy breastfeeding and milk production',
          'icon': '🤱',
          'order': 2,
          'status': 'active',
          'createdAt': firestore.FieldValue.serverTimestamp(),
        },
        {
          'name': 'Healing Herbs & Teas',
          'description':
              'Organic herbal teas and remedies for postpartum healing and wellness',
          'icon': '🍵',
          'order': 3,
          'status': 'active',
          'createdAt': firestore.FieldValue.serverTimestamp(),
        },
        {
          'name': 'Organic Body Care',
          'description':
              'Natural skincare and body care products for postpartum healing',
          'icon': '🧴',
          'order': 4,
          'status': 'active',
          'createdAt': firestore.FieldValue.serverTimestamp(),
        },
      ];

      // Create categories and get their IDs
      final categoryIdMap = <String, String>{};

      for (final categoryData in categories) {
        try {
          // Check if category exists
          final existing = await _firestore
              .collection('Categories')
              .where('name', isEqualTo: categoryData['name'])
              .get();

          String categoryId;
          if (existing.docs.isEmpty) {
            // Create new category
            final docRef = await _firestore
                .collection('Categories')
                .add(categoryData);
            categoryId = docRef.id;
            categoriesCreated++;
            print('✅ Created category: ${categoryData['name']}');
          } else {
            categoryId = existing.docs.first.id;
            print('⏭️  Category already exists: ${categoryData['name']}');
          }

          categoryIdMap[categoryData['name'] as String] = categoryId;
        } catch (e) {
          print('❌ Error creating category ${categoryData['name']}: $e');
          errors++;
        }
      }

      // Create products
      for (final productData in seedProducts) {
        try {
          // Get category ID
          final categoryName = productData['category'] as String;
          final categoryId = categoryIdMap[categoryName];

          if (categoryId == null) {
            print('⚠️  No category ID for: $categoryName');
            errors++;
            continue;
          }

          // Check if product already exists
          final existing = await _firestore
              .collection('Products')
              .where('name', isEqualTo: productData['name'])
              .get();

          if (existing.docs.isNotEmpty) {
            print('⏭️  Product already exists: ${productData['name']}');
            continue;
          }

          // Calculate final price if discount exists
          final price = (productData['price'] as num).toDouble();
          final discount = (productData['discount'] as num?)?.toDouble() ?? 0.0;
          final hasDiscount = discount > 0;
          final originalPrice = hasDiscount ? price : 0.0;
          final finalPrice = hasDiscount ? price * (1 - discount / 100) : price;

          // Prepare product data
          final productToCreate = {
            'name': productData['name'],
            'description': productData['description'],
            'price': finalPrice,
            'originalPrice': originalPrice,
            'hasDiscount': hasDiscount,
            'discountPercentage': discount,
            'categoryId': categoryId,
            'category': categoryName,
            'images': productData['images'],
            'stock': productData['stock'],
            'vendor': productData['vendor'],
            'isOrganic': productData['isOrganic'] ?? true,
            'isFeatured': productData['isFeatured'] ?? false,
            'tags': productData['tags'] ?? [],
            'rating': (productData['rating'] as num?)?.toDouble() ?? 4.5,
            'reviewCount': productData['reviewCount'] ?? 0,
            'status': 'active',
            'createdAt': firestore.FieldValue.serverTimestamp(),
            'updatedAt': firestore.FieldValue.serverTimestamp(),
          };

          // Create product
          await _firestore.collection('Products').add(productToCreate);
          productsCreated++;
          print('✅ Created product: ${productData['name']}');
        } catch (e) {
          print('❌ Error creating product ${productData['name']}: $e');
          errors++;
        }
      }

      print('🎉 Seeding complete!');
      print('📊 Categories created: $categoriesCreated');
      print('📦 Products created: $productsCreated');
      print('❌ Errors: $errors');

      return {
        'success': true,
        'categoriesCreated': categoriesCreated,
        'productsCreated': productsCreated,
        'errors': errors,
        'message':
            'Successfully seeded $productsCreated products in $categoriesCreated categories',
      };
    } catch (e) {
      print('❌ Fatal error during seeding: $e');
      return {
        'success': false,
        'error': e.toString(),
        'message': 'Failed to seed marketplace: ${e.toString()}',
      };
    }
  }

  /// Load seed products from data file
  Future<List<Map<String, dynamic>>> _getSeedProducts() async {
    // Return seed data from OrganicPostpartumSeedData class
    return OrganicPostpartumSeedData.products;
  }
}
