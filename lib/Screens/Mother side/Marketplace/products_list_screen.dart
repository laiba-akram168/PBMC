import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:pbmc/services/marketplace_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'product_detail_screen.dart';

class ProductsListScreen extends StatefulWidget {
  final Category? category;
  final String? searchQuery;
  final String? title;

  const ProductsListScreen({
    Key? key,
    this.category,
    this.searchQuery,
    this.title,
  }) : super(key: key);

  @override
  State<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends State<ProductsListScreen> {
  final MarketplaceService _service = MarketplaceService();
  final TextEditingController _searchController = TextEditingController();
  String _sortBy = 'newest'; // newest, price_low, price_high, popular
  String? _currentSearch;

  @override
  void initState() {
    super.initState();
    _currentSearch = widget.searchQuery;
    _searchController.text = widget.searchQuery ?? '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _screenTitle {
    if (widget.title != null) return widget.title!;
    if (widget.category != null) return widget.category!.name;
    if (widget.searchQuery != null) return 'Search Results';
    return 'All Products';
  }

  Stream<List<Product>> _getProductsStream() {
    if (widget.title == 'Bestsellers') {
      return _service.getFeaturedProducts();
    } else if (widget.title == 'New Arrivals') {
      return _service.getNewArrivals();
    } else {
      return _service.getProducts(
        categoryId: widget.category?.id,
        searchQuery: _currentSearch,
      );
    }
  }

  List<Product> _sortProducts(List<Product> products) {
    switch (_sortBy) {
      case 'price_low':
        products.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_high':
        products.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'popular':
        products.sort((a, b) => b.sales.compareTo(a.sales));
        break;
      case 'newest':
      default:
        products.sort((a, b) {
          final aDate = a.createdAt;
          final bDate = b.createdAt;
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1; // treat null as oldest -> push to end
          if (bDate == null) return -1;
          return bDate.compareTo(aDate); // newest first
        });
        break;
    }
    return products;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.primaryColor,
        title: Text(_screenTitle),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() {
                _sortBy = value;
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'newest',
                child: Row(
                  children: [
                    Icon(Icons.new_releases, size: 18.sp),
                    SizedBox(width: 8.w),
                    const Text('Newest First'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'popular',
                child: Row(
                  children: [
                    Icon(Icons.trending_up, size: 18.sp),
                    SizedBox(width: 8.w),
                    const Text('Most Popular'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'price_low',
                child: Row(
                  children: [
                    Icon(Icons.arrow_upward, size: 18.sp),
                    SizedBox(width: 8.w),
                    const Text('Price: Low to High'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'price_high',
                child: Row(
                  children: [
                    Icon(Icons.arrow_downward, size: 18.sp),
                    SizedBox(width: 8.w),
                    const Text('Price: High to Low'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: PBMCTheme.cardColor,
              border: Border(
                bottom: BorderSide(
                  color: PBMCTheme.primaryColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _currentSearch = null;
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(
                    color: PBMCTheme.primaryColor,
                    width: 2,
                  ),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 12.h,
                ),
              ),
              onSubmitted: (value) {
                setState(() {
                  _currentSearch = value.isEmpty ? null : value;
                });
              },
            ),
          ),

          // Products Grid
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _getProductsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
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
                          'Error loading products',
                          style: TextStyle(
                            fontSize: 16.sp,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 64.sp,
                          color: PBMCTheme.textSecondary,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'No products found',
                          style: TextStyle(
                            fontSize: 16.sp,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                        if (_currentSearch != null) ...[
                          SizedBox(height: 8.h),
                          Text(
                            'Try different keywords',
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                final products = _sortProducts(List.from(snapshot.data!));

                return GridView.builder(
                  padding: EdgeInsets.all(16.w),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 12.w,
                    mainAxisSpacing: 12.h,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    return _buildProductCard(products[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(productId: product.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: PBMCTheme.primaryColor.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(16.r),
                  ),
                  child: product.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          height: 160.h,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            height: 160.h,
                            color: PBMCTheme.primaryColor.withOpacity(0.2),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            height: 160.h,
                            color: PBMCTheme.primaryColor.withOpacity(0.2),
                            child: Icon(
                              Icons.image,
                              size: 50.sp,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                        )
                      : Container(
                          height: 160.h,
                          color: PBMCTheme.primaryColor.withOpacity(0.2),
                          child: Icon(
                            Icons.shopping_bag,
                            size: 50.sp,
                            color: PBMCTheme.primaryLight,
                          ),
                        ),
                ),
                if (product.hasDiscount)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: PBMCTheme.errorColor,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        '-${product.discountPercentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                if (product.isOutOfStock)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        'Out of Stock',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // Product Info
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PKR ${product.price.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: PBMCTheme.primaryLight,
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (product.hasDiscount)
                                Text(
                                  'PKR ${product.compareAtPrice!.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: PBMCTheme.textSecondary,
                                    fontSize: 11.sp,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (product.isLowStock && !product.isOutOfStock)
                      Padding(
                        padding: EdgeInsets.only(top: 4.h),
                        child: Text(
                          'Only ${product.stock} left!',
                          style: TextStyle(
                            color: PBMCTheme.warningColor,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
