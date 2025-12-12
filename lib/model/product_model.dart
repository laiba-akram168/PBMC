import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a marketplace product
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> images;
  final int stock;
  final String vendor;
  final bool isOrganic;
  final bool isFeatured;
  final List<String> tags;
  final double rating;
  final int reviewCount;
  final double discount;
  final DateTime createdAt;
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.images,
    required this.stock,
    required this.vendor,
    this.isOrganic = false,
    this.isFeatured = false,
    required this.tags,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.discount = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Calculate discounted price
  double get discountedPrice {
    if (discount > 0) {
      return price * (1 - discount / 100);
    }
    return price;
  }

  /// Check if product is in stock
  bool get isInStock => stock > 0;

  /// Check if product has discount
  bool get hasDiscount => discount > 0;

  /// Format price as currency string
  String get formattedPrice {
    return 'PKR ${(price / 100).toStringAsFixed(0)}';
  }

  String get formattedDiscountedPrice {
    return 'PKR ${(discountedPrice / 100).toStringAsFixed(0)}';
  }

  /// Convert from Firestore document
  factory Product.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      category: data['category'] ?? '',
      images: List<String>.from(data['images'] ?? []),
      stock: data['stock'] ?? 0,
      vendor: data['vendor'] ?? '',
      isOrganic: data['isOrganic'] ?? false,
      isFeatured: data['isFeatured'] ?? false,
      tags: List<String>.from(data['tags'] ?? []),
      rating: (data['rating'] ?? 0.0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      discount: (data['discount'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'category': category,
      'images': images,
      'stock': stock,
      'vendor': vendor,
      'isOrganic': isOrganic,
      'isFeatured': isFeatured,
      'tags': tags,
      'rating': rating,
      'reviewCount': reviewCount,
      'discount': discount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? category,
    List<String>? images,
    int? stock,
    String? vendor,
    bool? isOrganic,
    bool? isFeatured,
    List<String>? tags,
    double? rating,
    int? reviewCount,
    double? discount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      images: images ?? this.images,
      stock: stock ?? this.stock,
      vendor: vendor ?? this.vendor,
      isOrganic: isOrganic ?? this.isOrganic,
      isFeatured: isFeatured ?? this.isFeatured,
      tags: tags ?? this.tags,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      discount: discount ?? this.discount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
