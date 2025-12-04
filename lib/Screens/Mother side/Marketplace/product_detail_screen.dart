import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:pbmc/services/marketplace_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;

  const ProductDetailScreen({Key? key, required this.productId})
    : super(key: key);

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final MarketplaceService _service = MarketplaceService();
  int _quantity = 1;
  int _selectedImageIndex = 0;
  bool _isInWishlist = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkWishlist();
  }

  Future<void> _checkWishlist() async {
    final inWishlist = await _service.isInWishlist(widget.productId);
    setState(() {
      _isInWishlist = inWishlist;
    });
  }

  Future<void> _toggleWishlist(Product product) async {
    try {
      if (_isInWishlist) {
        await _service.removeFromWishlist(widget.productId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from wishlist'),
              backgroundColor: PBMCTheme.errorColor,
            ),
          );
        }
      } else {
        await _service.addToWishlist(widget.productId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Added to wishlist ❤️'),
              backgroundColor: PBMCTheme.successColor,
            ),
          );
        }
      }
      setState(() {
        _isInWishlist = !_isInWishlist;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _addToCart(Product product) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await _service.addToCart(product, quantity: _quantity);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added $_quantity ${_quantity > 1 ? 'items' : 'item'} to cart',
            ),
            backgroundColor: PBMCTheme.successColor,
            action: SnackBarAction(
              label: 'View Cart',
              textColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      body: FutureBuilder<Product?>(
        future: _service.getProductById(widget.productId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64.sp,
                    color: PBMCTheme.errorColor,
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Product not found',
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          final product = snapshot.data!;
          final images = product.images;

          return CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 400.h,
                pinned: true,
                backgroundColor: PBMCTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    children: [
                      // Image Gallery
                      PageView.builder(
                        itemCount: images.isNotEmpty ? images.length : 1,
                        onPageChanged: (index) {
                          setState(() {
                            _selectedImageIndex = index;
                          });
                        },
                        itemBuilder: (context, index) {
                          if (images.isEmpty) {
                            return Container(
                              color: PBMCTheme.primaryColor.withOpacity(0.2),
                              child: Icon(
                                Icons.shopping_bag,
                                size: 100.sp,
                                color: PBMCTheme.primaryLight,
                              ),
                            );
                          }
                          return CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: PBMCTheme.primaryColor.withOpacity(0.2),
                              child: Icon(
                                Icons.image,
                                size: 100.sp,
                                color: PBMCTheme.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                      // Image Indicators
                      if (images.length > 1)
                        Positioned(
                          bottom: 16.h,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              images.length,
                              (index) => Container(
                                width: 8.w,
                                height: 8.h,
                                margin: EdgeInsets.symmetric(horizontal: 4.w),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _selectedImageIndex == index
                                      ? Colors.white
                                      : Colors.white.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Discount Badge
                      if (product.hasDiscount)
                        Positioned(
                          top: 60.h,
                          left: 16.w,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: PBMCTheme.errorColor,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              '${product.discountPercentage.toStringAsFixed(0)}% OFF',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(
                      _isInWishlist ? Icons.favorite : Icons.favorite_border,
                      color: _isInWishlist ? Colors.red : Colors.white,
                    ),
                    onPressed: () => _toggleWishlist(product),
                  ),
                ],
              ),

              // Product Details
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: PBMCTheme.cardColor,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  padding: EdgeInsets.all(20.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title and Price
                      Text(
                        product.name,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Text(
                            'PKR ${product.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: PBMCTheme.primaryLight,
                              fontSize: 28.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (product.hasDiscount) ...[
                            SizedBox(width: 12.w),
                            Text(
                              'PKR ${product.compareAtPrice!.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 16.sp,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Stock Status
                      SizedBox(height: 16.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: product.isOutOfStock
                              ? PBMCTheme.errorColor.withOpacity(0.2)
                              : product.isLowStock
                              ? PBMCTheme.warningColor.withOpacity(0.2)
                              : PBMCTheme.successColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          product.isOutOfStock
                              ? '❌ Out of Stock'
                              : product.isLowStock
                              ? '⚠️ Only ${product.stock} left in stock'
                              : '✅ In Stock (${product.stock} available)',
                          style: TextStyle(
                            color: product.isOutOfStock
                                ? PBMCTheme.errorColor
                                : product.isLowStock
                                ? PBMCTheme.warningColor
                                : PBMCTheme.successColor,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      // Description
                      SizedBox(height: 24.h),
                      Text(
                        'Description',
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        product.description,
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 14.sp,
                          height: 1.5,
                        ),
                      ),

                      // Tags
                      if (product.tags.isNotEmpty) ...[
                        SizedBox(height: 20.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: product.tags.map((tag) {
                            return Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: PBMCTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: PBMCTheme.primaryColor.withOpacity(
                                    0.3,
                                  ),
                                ),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                  color: PBMCTheme.primaryLight,
                                  fontSize: 12.sp,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      // Product Stats
                      SizedBox(height: 24.h),
                      Row(
                        children: [
                          _buildStatItem('👁️', '${product.views} views'),
                          SizedBox(width: 20.w),
                          _buildStatItem('🛒', '${product.sales} sold'),
                        ],
                      ),

                      // Quantity Selector
                      if (!product.isOutOfStock) ...[
                        SizedBox(height: 24.h),
                        Text(
                          'Quantity',
                          style: TextStyle(
                            color: PBMCTheme.textPrimary,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (_quantity > 1) {
                                  setState(() {
                                    _quantity--;
                                  });
                                }
                              },
                              icon: const Icon(Icons.remove_circle_outline),
                              color: PBMCTheme.primaryLight,
                            ),
                            Container(
                              width: 50.w,
                              height: 40.h,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: PBMCTheme.primaryColor,
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Center(
                                child: Text(
                                  '$_quantity',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (_quantity < product.stock) {
                                  setState(() {
                                    _quantity++;
                                  });
                                }
                              },
                              icon: const Icon(Icons.add_circle_outline),
                              color: PBMCTheme.primaryLight,
                            ),
                            SizedBox(width: 12.w),
                            Text(
                              'Max: ${product.stock}',
                              style: TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 14.sp,
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Related Products
                      SizedBox(height: 32.h),
                      Text(
                        'You May Also Like',
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _buildRelatedProducts(product.categoryId),

                      SizedBox(height: 100.h), // Space for bottom button
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomSheet: FutureBuilder<Product?>(
        future: _service.getProductById(widget.productId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final product = snapshot.data!;

          return Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: PBMCTheme.cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              child: ElevatedButton(
                onPressed: product.isOutOfStock || _isLoading
                    ? null
                    : () => _addToCart(product),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.primaryColor,
                  minimumSize: Size(double.infinity, 50.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        product.isOutOfStock ? 'Out of Stock' : 'Add to Cart',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String emoji, String text) {
    return Row(
      children: [
        Text(emoji, style: TextStyle(fontSize: 16.sp)),
        SizedBox(width: 4.w),
        Text(
          text,
          style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
        ),
      ],
    );
  }

  Widget _buildRelatedProducts(String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) {
      return SizedBox(
        height: 220.h,
        child: Center(
          child: Text(
            'No related products',
            style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
          ),
        ),
      );
    }

    return SizedBox(
      height: 220.h,
      child: StreamBuilder<List<Product>>(
        stream: _service.getRelatedProducts(categoryId, widget.productId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'No related products',
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                  fontSize: 14.sp,
                ),
              ),
            );
          }

          final products = snapshot.data!;

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return GestureDetector(
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductDetailScreen(productId: product.id),
                    ),
                  );
                },
                child: Container(
                  width: 150.w,
                  margin: EdgeInsets.only(right: 12.w),
                  decoration: BoxDecoration(
                    color: PBMCTheme.scaffoldBackground,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: PBMCTheme.primaryColor.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12.r),
                        ),
                        child: product.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: product.imageUrl!,
                                height: 120.h,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                height: 120.h,
                                color: PBMCTheme.primaryColor.withOpacity(0.2),
                                child: Icon(Icons.shopping_bag, size: 40.sp),
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(8.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'PKR ${product.price.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: PBMCTheme.primaryLight,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
