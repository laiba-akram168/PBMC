import 'package:flutter/foundation.dart';
import '../model/product_model.dart';

/// Cart item representing a product in the shopping cart
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  /// Calculate item subtotal
  double get subtotal {
    return product.discountedPrice * quantity;
  }

  /// Format subtotal as currency string
  String get formattedSubtotal {
    return '\$${(subtotal / 100).toStringAsFixed(2)}';
  }
}

/// Service for managing shopping cart
class CartService extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  /// Get all cart items
  List<CartItem> get items => _items.values.toList();

  /// Get total number of items in cart
  int get itemCount =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  /// Get cart subtotal
  double get subtotal {
    return _items.values.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  /// Calculate tax (8% for example)
  double get tax => subtotal * 0.08;

  /// Calculate shipping cost
  double get shippingCost {
    if (subtotal == 0) return 0;
    if (subtotal >= 5000) return 0;
    return 599;
  }

  /// Calculate total
  double get total => subtotal + tax + shippingCost;

  /// Format subtotal as currency string
  String get formattedSubtotal {
    return '\$${(subtotal / 100).toStringAsFixed(2)}';
  }

  /// Format tax as currency string
  String get formattedTax {
    return '\$${(tax / 100).toStringAsFixed(2)}';
  }

  /// Format shipping cost as currency string
  String get formattedShippingCost {
    return '\$${(shippingCost / 100).toStringAsFixed(2)}';
  }

  /// Format total as currency string
  String get formattedTotal {
    return '\$${(total / 100).toStringAsFixed(2)}';
  }

  /// Check if cart is empty
  bool get isEmpty => _items.isEmpty;

  /// Check if cart is not empty
  bool get isNotEmpty => _items.isNotEmpty;

  /// Add product to cart
  void addItem(Product product, {int quantity = 1}) {
    if (_items.containsKey(product.id)) {
      // Update quantity if product already in cart
      _items[product.id]!.quantity += quantity;
    } else {
      // Add new item to cart
      _items[product.id] = CartItem(product: product, quantity: quantity);
    }
    notifyListeners();
  }

  /// Remove product from cart
  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  /// Update product quantity in cart
  void updateQuantity(String productId, int quantity) {
    if (_items.containsKey(productId)) {
      if (quantity <= 0) {
        removeItem(productId);
      } else {
        _items[productId]!.quantity = quantity;
        notifyListeners();
      }
    }
  }

  /// Increase product quantity by 1
  void increaseQuantity(String productId) {
    if (_items.containsKey(productId)) {
      _items[productId]!.quantity++;
      notifyListeners();
    }
  }

  /// Decrease product quantity by 1
  void decreaseQuantity(String productId) {
    if (_items.containsKey(productId)) {
      if (_items[productId]!.quantity > 1) {
        _items[productId]!.quantity--;
        notifyListeners();
      } else {
        removeItem(productId);
      }
    }
  }

  /// Clear all items from cart
  void clear() {
    _items.clear();
    notifyListeners();
  }

  /// Check if product is in cart
  bool containsProduct(String productId) {
    return _items.containsKey(productId);
  }

  /// Get quantity of product in cart
  int getQuantity(String productId) {
    return _items[productId]?.quantity ?? 0;
  }

  /// Get cart item by product ID
  CartItem? getItem(String productId) {
    return _items[productId];
  }
}
