# 🚀 Quick Start - PBMC Marketplace

## What's Been Created

A complete e-commerce marketplace system with:
- ✅ Product catalog with 50+ organic products
- ✅ Shopping cart with real-time updates
- ✅ Complete checkout flow
- ✅ Order tracking system
- ✅ Firebase backend integration
- ✅ Order notifications

---

## 🔥 Immediate Setup (5 minutes)

### Step 1: Add Provider Package
```bash
flutter pub add provider
```

### Step 2: Update main.dart

Wrap your app with the CartService provider:

```dart
import 'package:provider/provider.dart';
import 'services/cart_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => CartService(),
      child: MyApp(),
    ),
  );
}
```

### Step 3: Seed Products

Run this in your terminal:
```bash
cd functions
node seed-organic-products.js
```

This creates 50+ products in Firestore under `marketplace_products` collection.

### Step 4: Add Navigation

In your app, navigate to the marketplace:
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const MarketplaceScreen(),
  ),
);
```

Or add a route:
```dart
'/marketplace': (context) => const MarketplaceScreen(),
```

### Step 5: Deploy Functions (Optional but recommended)

```bash
cd functions
firebase deploy --only functions:onOrderCreated,functions:onOrderStatusChanged
```

---

## 📱 Available Screens

Import and use these screens:

```dart
// Product browsing
import 'package:pbmc/Screens/marketplace/marketplace_screen.dart';
import 'package:pbmc/Screens/marketplace/product_detail_screen.dart';

// Shopping & checkout
import 'package:pbmc/Screens/marketplace/cart_screen.dart';
import 'package:pbmc/Screens/marketplace/checkout_screen.dart';

// Orders
import 'package:pbmc/Screens/marketplace/orders_list_screen.dart';
import 'package:pbmc/Screens/marketplace/order_details_screen.dart';
```

---

## 🎯 Test the Flow

1. **Browse Products**: Open `MarketplaceScreen()`
2. **View Details**: Tap any product
3. **Add to Cart**: Select quantity and add
4. **View Cart**: Tap cart icon in app bar
5. **Checkout**: Fill shipping info and place order
6. **Track Order**: View in `OrdersListScreen()`

---

## 💡 Quick Features

### Shopping Cart Usage
```dart
// Access cart anywhere
final cart = Provider.of<CartService>(context);

// Add item
cart.addItem(product, quantity: 2);

// Get cart info
print('Items: ${cart.itemCount}');
print('Total: ${cart.formattedTotal}');

// Clear cart
cart.clear();
```

### Product Service
```dart
final productService = ProductService();

// Get all products
Stream<List<Product>> products = productService.getAllProducts();

// Get featured products
Stream<List<Product>> featured = productService.getFeaturedProducts();

// Search products
List<Product> results = await productService.searchProducts('vitamin');
```

### Order Service
```dart
final orderService = OrderService();

// Get user orders
Stream<List<Order>> orders = orderService.getUserOrders();

// Get order details
Order? order = await orderService.getOrderById(orderId);

// Cancel order
await orderService.cancelOrder(orderId);
```

---

## 🎨 Customization

### Change Tax Rate
In `lib/services/cart_service.dart`:
```dart
double get tax => subtotal * 0.08; // Change 0.08 to your rate
```

### Change Shipping Cost
```dart
double get shippingCost {
  if (subtotal >= 5000) return 0; // Free over $50
  return 599; // $5.99 flat rate
}
```

### Product Categories
Categories are auto-generated from products. Current categories:
- Vitamins & Supplements
- Herbal Teas
- Personal Care
- Healing Foods
- Health Devices

---

## 🔐 Firestore Security Rules

Add these rules to Firebase Console → Firestore → Rules:

```javascript
match /marketplace_products/{productId} {
  allow read: if true;
  allow write: if request.auth != null && 
               get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
}

match /orders/{orderId} {
  allow read: if request.auth != null && 
              (resource.data.userId == request.auth.uid || 
               get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true);
  allow create: if request.auth != null && 
                request.resource.data.userId == request.auth.uid;
  allow update: if request.auth != null && 
                get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
}
```

---

## 🐛 Troubleshooting

### Products not showing?
1. Check if seed script ran successfully
2. Open Firebase Console → Firestore
3. Verify `marketplace_products` collection exists

### Cart not working?
1. Ensure Provider is wrapping your app
2. Check `main.dart` has `ChangeNotifierProvider`

### Orders not saving?
1. User must be authenticated
2. Check Firestore rules
3. Verify Firebase initialization

---

## 📝 Example Integration

```dart
// In your home screen or drawer
ListTile(
  leading: Icon(Icons.shopping_bag),
  title: Text('Marketplace'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MarketplaceScreen(),
      ),
    );
  },
),

ListTile(
  leading: Icon(Icons.receipt_long),
  title: Text('My Orders'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrdersListScreen(),
      ),
    );
  },
),
```

---

## ✨ Features Available

- [x] Product listing with images
- [x] Product search and filters
- [x] Shopping cart management
- [x] Checkout with shipping address
- [x] Multiple payment methods
- [x] Order placement
- [x] Order tracking timeline
- [x] Order cancellation
- [x] Stock management
- [x] Price calculations (tax, shipping, discounts)
- [x] Order notifications (Firebase Functions)
- [x] Order statistics

---

## 🎉 You're All Set!

The marketplace is fully functional. Just add the provider, seed the products, and start shopping!

**Full documentation**: See `MARKETPLACE_SETUP.md` for detailed information.

**Need help?** Check the individual screen files for inline documentation.
