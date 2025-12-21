import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../model/product_model.dart';
import '../../services/product_service.dart';
import '../../services/cart_service.dart';
import '../../constants/pbmc_theme.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';

/// Main marketplace screen showing product listings
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({Key? key}) : super(key: key);

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final ProductService _productService = ProductService();
  String _selectedCategory = 'All';
  String _searchQuery = '';
  bool _showOnlyOrganic = false;
  bool _showOnlyDiscounted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Marketplace',
          style: TextStyle(color: PBMCTheme.motherTextPrimary),
        ),
        backgroundColor: PBMCTheme.motherCardLight,
        elevation: 0,
        iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PBMCTheme.motherCardGradient,
          ),
        ),
        actions: [
          Consumer<CartService>(
            builder: (context, cart, child) {
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CartScreen(),
                        ),
                      );
                    },
                  ),
                  if (cart.itemCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: PBMCTheme.motherPrimary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${cart.itemCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                style: TextStyle(color: PBMCTheme.motherTextPrimary),
                decoration: InputDecoration(
                  hintText: 'Search products...',
                  hintStyle: TextStyle(
                    color: PBMCTheme.motherTextSecondary.withOpacity(0.6),
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: PBMCTheme.motherPrimary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: PBMCTheme.motherCardLight,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),

            // Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Organic'),
                    selected: _showOnlyOrganic,
                    selectedColor: PBMCTheme.motherAccent,
                    checkmarkColor: PBMCTheme.motherPrimary,
                    backgroundColor: PBMCTheme.motherCardLight,
                    labelStyle: TextStyle(
                      color: _showOnlyOrganic
                          ? PBMCTheme.motherTextPrimary
                          : PBMCTheme.motherTextSecondary,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _showOnlyOrganic = selected;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('On Sale'),
                    selected: _showOnlyDiscounted,
                    selectedColor: PBMCTheme.motherAccent,
                    checkmarkColor: PBMCTheme.motherPrimary,
                    backgroundColor: PBMCTheme.motherCardLight,
                    labelStyle: TextStyle(
                      color: _showOnlyDiscounted
                          ? PBMCTheme.motherTextPrimary
                          : PBMCTheme.motherTextSecondary,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _showOnlyDiscounted = selected;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  FutureBuilder<List<String>>(
                    future: _productService.getCategories(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();

                      return Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedCategory == 'All',
                            selectedColor: PBMCTheme.motherPrimary,
                            backgroundColor: PBMCTheme.motherCardLight,
                            labelStyle: TextStyle(
                              color: _selectedCategory == 'All'
                                  ? Colors.white
                                  : PBMCTheme.motherTextSecondary,
                            ),
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = 'All';
                              });
                            },
                          ),
                          ...snapshot.data!.map((category) {
                            return ChoiceChip(
                              label: Text(category),
                              selected: _selectedCategory == category,
                              selectedColor: PBMCTheme.motherPrimary,
                              backgroundColor: PBMCTheme.motherCardLight,
                              labelStyle: TextStyle(
                                color: _selectedCategory == category
                                    ? Colors.white
                                    : PBMCTheme.motherTextSecondary,
                              ),
                              onSelected: (selected) {
                                setState(() {
                                  _selectedCategory = category;
                                });
                              },
                            );
                          }),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Product grid
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: _getProductStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: PBMCTheme.motherPrimary,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snapshot.error}',
                        style: TextStyle(color: PBMCTheme.motherTextPrimary),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Text(
                        'No products found',
                        style: TextStyle(color: PBMCTheme.motherTextPrimary),
                      ),
                    );
                  }

                  final products = _filterProducts(snapshot.data!);

                  if (products.isEmpty) {
                    return Center(
                      child: Text(
                        'No products match your filters',
                        style: TextStyle(color: PBMCTheme.motherTextPrimary),
                      ),
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.7,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      return ProductCard(product: products[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Stream<List<Product>> _getProductStream() {
    if (_selectedCategory != 'All') {
      return _productService.getProductsByCategory(_selectedCategory);
    }
    return _productService.getAllProducts();
  }

  List<Product> _filterProducts(List<Product> products) {
    var filtered = products;

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final lowercaseQuery = _searchQuery.toLowerCase();
      filtered = filtered.where((product) {
        return product.name.toLowerCase().contains(lowercaseQuery) ||
            product.description.toLowerCase().contains(lowercaseQuery) ||
            product.tags.any(
              (tag) => tag.toLowerCase().contains(lowercaseQuery),
            );
      }).toList();
    }

    // Filter by organic
    if (_showOnlyOrganic) {
      filtered = filtered.where((product) => product.isOrganic).toList();
    }

    // Filter by discounted
    if (_showOnlyDiscounted) {
      filtered = filtered.where((product) => product.hasDiscount).toList();
    }

    return filtered;
  }
}

/// Product card widget
class ProductCard extends StatelessWidget {
  final Product product;

  const ProductCard({Key? key, required this.product}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.network(
                      product.images.isNotEmpty
                          ? product.images.first
                          : 'https://via.placeholder.com/300',
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.image_not_supported),
                        );
                      },
                    ),
                  ),
                  // Discount badge
                  if (product.hasDiscount)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: PBMCTheme.motherPrimary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '-${product.discount.toInt()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  // Organic badge
                  if (product.isOrganic)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Icon(
                        Icons.eco,
                        color: PBMCTheme.motherSecondary,
                        size: 24,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product name
                  Text(
                    product.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // Rating
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        color: PBMCTheme.motherPrimary,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 12,
                          color: const Color.fromARGB(255, 254, 254, 254),
                        ),
                      ),
                      Text(
                        ' (${product.reviewCount})',
                        style: TextStyle(
                          fontSize: 12,
                          color: PBMCTheme.motherTextSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Price
                  if (product.hasDiscount)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.formattedPrice,
                          style: TextStyle(
                            fontSize: 11,
                            color: const Color.fromARGB(255, 255, 255, 255),
                            decoration: TextDecoration.lineThrough,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          product.formattedDiscountedPrice,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: const Color.fromARGB(255, 255, 255, 255),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    )
                  else
                    Text(
                      product.formattedPrice,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: PBMCTheme.motherTextPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
