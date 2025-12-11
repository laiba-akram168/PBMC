import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/product_model.dart';

/// Service for managing marketplace products
class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'marketplace_products';

  /// Get all products
  Stream<List<Product>> getAllProducts() {
    return _firestore
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  /// Get featured products
  Stream<List<Product>> getFeaturedProducts() {
    return _firestore
        .collection(_collectionName)
        .where('isFeatured', isEqualTo: true)
        .orderBy('rating', descending: true)
        .limit(10)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  /// Get products by category
  Stream<List<Product>> getProductsByCategory(String category) {
    return _firestore
        .collection(_collectionName)
        .where('category', isEqualTo: category)
        .orderBy('rating', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  /// Get organic products
  Stream<List<Product>> getOrganicProducts() {
    return _firestore
        .collection(_collectionName)
        .where('isOrganic', isEqualTo: true)
        .orderBy('rating', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  /// Get products with discount
  Stream<List<Product>> getDiscountedProducts() {
    return _firestore
        .collection(_collectionName)
        .where('discount', isGreaterThan: 0)
        .orderBy('discount', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  /// Search products by name or description
  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return [];

    final snapshot = await _firestore.collection(_collectionName).get();
    final allProducts = snapshot.docs
        .map((doc) => Product.fromFirestore(doc))
        .toList();

    // Simple search implementation
    final lowercaseQuery = query.toLowerCase();
    return allProducts.where((product) {
      return product.name.toLowerCase().contains(lowercaseQuery) ||
          product.description.toLowerCase().contains(lowercaseQuery) ||
          product.tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery));
    }).toList();
  }

  /// Get product by ID
  Future<Product?> getProductById(String productId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(productId)
          .get();
      if (doc.exists) {
        return Product.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting product: $e');
      return null;
    }
  }

  /// Get all categories
  Future<List<String>> getCategories() async {
    try {
      final snapshot = await _firestore.collection(_collectionName).get();
      final categories = <String>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['category'] != null) {
          categories.add(data['category'] as String);
        }
      }
      return categories.toList()..sort();
    } catch (e) {
      print('Error getting categories: $e');
      return [];
    }
  }

  /// Update product stock
  Future<void> updateStock(String productId, int newStock) async {
    try {
      await _firestore.collection(_collectionName).doc(productId).update({
        'stock': newStock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating stock: $e');
      rethrow;
    }
  }

  /// Decrease product stock (after purchase)
  Future<void> decreaseStock(String productId, int quantity) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final productRef = _firestore
            .collection(_collectionName)
            .doc(productId);
        final productDoc = await transaction.get(productRef);

        if (!productDoc.exists) {
          throw Exception('Product not found');
        }

        final currentStock = productDoc.data()?['stock'] ?? 0;
        final newStock = currentStock - quantity;

        if (newStock < 0) {
          throw Exception('Insufficient stock');
        }

        transaction.update(productRef, {
          'stock': newStock,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      print('Error decreasing stock: $e');
      rethrow;
    }
  }

  /// Add or update product (admin only)
  Future<String> saveProduct(Product product) async {
    try {
      if (product.id.isEmpty) {
        // Create new product
        final docRef = await _firestore
            .collection(_collectionName)
            .add(product.toFirestore());
        return docRef.id;
      } else {
        // Update existing product
        await _firestore
            .collection(_collectionName)
            .doc(product.id)
            .set(product.toFirestore(), SetOptions(merge: true));
        return product.id;
      }
    } catch (e) {
      print('Error saving product: $e');
      rethrow;
    }
  }

  /// Delete product (admin only)
  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection(_collectionName).doc(productId).delete();
    } catch (e) {
      print('Error deleting product: $e');
      rethrow;
    }
  }
}
