
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'MarketplaceCheckout.dart';

class PostpartumMarketplace extends StatefulWidget {
  const PostpartumMarketplace({super.key});

  @override
  State<PostpartumMarketplace> createState() => _PostpartumMarketplaceState();
}

class _PostpartumMarketplaceState extends State<PostpartumMarketplace> {
  final GlobalKey<AnimatedListState> _cartListKey = GlobalKey<AnimatedListState>();
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _cartItems = [];
  double _cartTotal = 0.0;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  // Load cart from Firestore
  Future<void> _loadCart() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('user_carts').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          _cartItems = List<Map<String, dynamic>>.from(data['items'] ?? []);
          _updateCartTotal();
        });
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    }
  }

  // Save cart to Firestore
  Future<void> _saveCart() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('user_carts').doc(user.uid).set({
        'items': _cartItems,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  // Update cart total (supports price as 'PKR 1,234' or 1234.0)
  void _updateCartTotal() {
    double total = 0;
    for (var item in _cartItems) {
      final dynamic priceRaw = item['price'];
      double price;
      if (priceRaw is num) {
        price = priceRaw.toDouble();
      } else {
        final priceStr = priceRaw.toString().replaceAll(RegExp(r'[^0-9.]'), '');
        price = double.tryParse(priceStr) ?? 0;
      }
      final quantity = (item['quantity'] ?? 1) as int;
      total += price * quantity;
    }
    setState(() => _cartTotal = total);
  }

  // Add item to cart
  void _addToCart(Map<String, dynamic> product) {
    final index = _cartItems.indexWhere((item) => item['id'] == product['id']);

    setState(() {
      if (index != -1) {
        _cartItems[index]['quantity'] = (_cartItems[index]['quantity'] ?? 1) + 1;
      } else {
        _cartItems.add({
          ...product,
          'quantity': 1,
        });
        _cartListKey.currentState?.insertItem(_cartItems.length - 1);
      }
      _updateCartTotal();
    });

    _saveCart();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product['name']} added to cart'), duration: const Duration(seconds: 2)),
    );
  }

  // Remove item from cart
  void _removeFromCart(int index) {
    if (index >= 0 && index < _cartItems.length) {
      final removed = _cartItems.removeAt(index);
      _cartListKey.currentState?.removeItem(
        index,
        (context, animation) => SizeTransition(
          sizeFactor: animation,
          child: _buildCartItem(removed, index, removedView: true),
        ),
        duration: const Duration(milliseconds: 220),
      );
      _updateCartTotal();
      _saveCart();
    }
  }

  // Increase/decrease quantity
  void _incQty(int index) {
    _cartItems[index]['quantity'] = (_cartItems[index]['quantity'] ?? 1) + 1;
    setState(_updateCartTotal);
    _saveCart();
  }

  void _decQty(int index) {
    final current = (_cartItems[index]['quantity'] ?? 1) as int;
    if (current <= 1) {
      _removeFromCart(index);
    } else {
      _cartItems[index]['quantity'] = current - 1;
      setState(_updateCartTotal);
      _saveCart();
    }
  }

  // Products (your list as provided)
  final List<Map<String, dynamic>> _products = [
    {
      'id': 'as1',
      'name': 'Panjiri Mix',
      'category': 'Traditional',
      'price': 'PKR 3,699',
      'image': 'https://th.bing.com/th/id/OIP.TrzeVrdXbQ-dATEbjUMoxAHaHa?r=0&rs=1&pid=ImgDetMain&cb=idpwebp2&o=7&rm=3',
      'rating': 4.9,
      'description': 'Nutrient-rich Punjabi postpartum blend with whole wheat flour, nuts and herbs',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as2',
      'name': 'Organic Desi Ghee',
      'category': 'Traditional',
      'price': 'PKR 6,997',
      'image': 'https://th.bing.com/th/id/OIP.aGdNA7N6i6P__86P4mi7pAHaHa?w=188&h=188&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.8,
      'description': 'Pure A2 bilona method ghee for postpartum recovery',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as3',
      'name': 'Dry Ginger Powder (Saunth)',
      'category': 'Traditional',
      'price': 'PKR 2,517',
      'image': 'https://th.bing.com/th/id/OIP.-qe6NZR675pUVSx8uZVdMQHaHa?w=163&h=180&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.7,
      'description': 'Traditional digestive aid for postpartum recovery',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as4',
      'name': 'Ajwain (Carom Seeds)',
      'category': 'Traditional',
      'price': 'PKR 1,677',
      'image': 'https://th.bing.com/th/id/OIP.gfgenfBnA32xahdNlg7s5wHaFj?w=255&h=191&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.6,
      'description': 'Helps with digestion and gas relief postpartum',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as5',
      'name': 'Shatavari Powder',
      'category': 'Traditional',
      'price': 'PKR 5,317',
      'image': 'https://th.bing.com/th/id/OIP.ENX_9D3IcSvJABjaGgv9ZQHaK2?w=128&h=188&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.8,
      'description': 'Ayurvedic galactagogue to support lactation',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as6',
      'name': 'Methi Ladoo',
      'category': 'Traditional',
      'price': 'PKR 4,197',
      'image': 'https://th.bing.com/th/id/OIP.h941kkkKmDCXANiwLAzoSQHaHa?w=201&h=201&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.7,
      'description': 'Fenugreek sweet balls for milk production and recovery',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as7',
      'name': 'Coconut Oil (Cold Pressed)',
      'category': 'Traditional',
      'price': 'PKR 4,477',
      'image': 'https://th.bing.com/th/id/OIP.TTuq8UmwZ97vdetzt1RxZAHaFj?w=246&h=184&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.9,
      'description': 'Virgin coconut oil for massage and cooking',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as8',
      'name': 'Gond Katira',
      'category': 'Traditional',
      'price': 'PKR 2,797',
      'image': 'https://th.bing.com/th/id/OIP.ml0ygx6GvPOmfEBNr7jsiQHaHa?r=0&rs=1&pid=ImgDetMain&cb=idpwebp2&o=7&rm=3',
      'rating': 4.5,
      'description': 'Natural coolant and energy booster',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as9',
      'name': 'Badam Pak',
      'category': 'Traditional',
      'price': 'PKR 4,757',
      'image': 'https://th.bing.com/th/id/OIP.HBi_NFdp6WXOcJixm3TYUgHaLX?w=133&h=186&c=7&r=0&o=5&dpr=1.3&pid=1.7',
      'rating': 4.8,
      'description': 'Almond-based energy sweet for new mothers',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'as10',
      'name': 'Jaggery (Gur)',
      'category': 'Traditional',
      'price': 'PKR 2,237',
      'image': 'https://th.bing.com/th/id/OIP.iSsew-0DSgt1uq1HxNRiCwHaFJ?w=258&h=180&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.7,
      'description': 'Natural iron-rich sweetener for postpartum foods',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'wm7',
      'name': 'Postnatal Probiotics',
      'category': 'Vitamins',
      'price': 'PKR 8,397', // formatted in PKR
      'image': 'https://th.bing.com/th/id/OIP.Uys7tjK4HJRCFkv8Ho800wAAAA?r=0&rs=1&pid=ImgDetMain&cb=idpwebp2&o=7&rm=3',
      'rating': 4.7,
      'description': 'Targeted probiotic for postpartum gut health',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'wm8',
      'name': 'Scars away',
      'category': 'Vitamins',
      'price': 'PKR 8,397',
      'image': 'https://i5.walmartimages.com/asr/1a3ebee0-dc2c-4da9-8787-a58e17359a9d_1.f7ba4b05d3edd7f39272f6bd57fcc0a7.jpeg?odnWidth=612&odnHeight=612&odnBg=ffffff',
      'rating': 4.7,
      'description': 'Targeted probiotic for postpartum gut health',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'nt1',
      'name': 'Iron & Calcium Capsules',
      'category': 'Nutrition',
      'price': 'PKR 5,597',
      'image': 'https://5.imimg.com/data5/SELLER/Default/2022/8/ZD/LY/DC/116728969/calcium-iron-1000x1000.jpg',
      'rating': 4.8,
      'description': 'Supports bone health and postpartum iron levels',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'nt2',
      'name': 'Lactation Support Granules',
      'category': 'Nutrition',
      'price': 'PKR 4,060',
      'image': 'https://th.bing.com/th/id/OIP.SybcE4DfV_v99EvzBpcXeAHaNw?w=115&h=191&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.6,
      'description': 'Granular mix to improve milk flow and nutrition',
      'organic': true,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'hb1',
      'name': 'Fenugreek Capsules',
      'category': 'Herbal',
      'price': 'PKR 3,290',
      'image': 'https://th.bing.com/th/id/OIP.OszHPoiI3nr8jhBc1rgWkgHaHa?w=185&h=185&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.7,
      'description': 'Supports lactation and hormone balance',
      'organic': true,
      'inStock': true,
      'traditional': true,
    },
    {
      'id': 'hb2',
      'name': 'Chamomile Relaxing Tea',
      'category': 'Herbal',
      'price': 'PKR 2,237',
      'image': 'https://th.bing.com/th/id/OIP.egpX1J3CzoWoiL8nufAUKgHaHa?w=185&h=185&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.6,
      'description': 'Calming tea for rest and anxiety relief',
      'organic': true,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'rc1',
      'name': 'Perineal Cold Packs',
      'category': 'Recovery',
      'price': 'PKR 3,917',
      'image': 'https://th.bing.com/th/id/OIP.whIahXt3fNkFL121MGbn-AHaHa?w=194&h=194&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.8,
      'description': 'Instant relief for postpartum swelling and soreness',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'rc2',
      'name': 'Postpartum Belly Wrap',
      'category': 'Recovery',
      'price': 'PKR 8,386',
      'image': 'https://th.bing.com/th/id/OIP.4chPtuwNulLmcYtmjye7kgHaHa?w=180&h=180&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.9,
      'description': 'Supports abdominal muscles and reduces swelling',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'wl1',
      'name': 'Aromatherapy Diffuser',
      'category': 'Wellness',
      'price': 'PKR 6,157',
      'image': 'https://th.bing.com/th/id/OIP.6WUGfvYT1XvDakR16bZOWgHaGR?w=173&h=180&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3',
      'rating': 4.7,
      'description': 'Promotes relaxation and mental clarity during recovery',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
    {
      'id': 'wl2',
      'name': 'Postpartum Self-Care Journal',
      'category': 'Wellness',
      'price': 'PKR 3,500',
      'image': 'https://www.bing.com/th/id/OIP.FAWUE75du55BwaqML1Cs2gHaLH?w=125&h=188&c=7&r=0&o=7&dpr=1.3&pid=1.7&rm=3&r=0',
      'rating': 4.6,
      'description': 'Track mood, symptoms, milestones, and gratitude',
      'organic': false,
      'inStock': true,
      'traditional': false,
    },
  ];

  final List<String> _categories = [
    'All',
    'Traditional',
    'Vitamins',
    'Herbal',
    'Recovery',
    'Nutrition',
    'Wellness'
  ];

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context, designSize: const Size(360, 690));

    final filteredProducts = _currentIndex == 0
        ? _products.where(_searchFilter).toList()
        : _products.where((p) => p['category'] == _categories[_currentIndex]).where(_searchFilter).toList();

    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Postpartum Essentials',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18.sp),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.shopping_cart, color: Colors.white, size: 24.w),
                if (_cartItems.isNotEmpty)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                      constraints: BoxConstraints(minWidth: 18.w, minHeight: 18.w),
                      child: Text(
                        '${_cartItems.fold<int>(0, (a, b) => a + (b['quantity'] ?? 1) as int)}',
                        style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => _showCart(context),
          ),
        ],
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: PBMCTheme.buildBackground(
        child: Column(
          children: [
            // Modern Search Bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Container(
                height: 42.h,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30.r)),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: Colors.black87, fontSize: 14.sp),
                  decoration: InputDecoration(
                    hintText: 'Search essentials...',
                    hintStyle: TextStyle(color: Colors.black45, fontSize: 14.sp),
                    prefixIcon: Icon(Icons.search, color: Colors.black54, size: 20.w),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),

            // Category Chips
            SizedBox(
              height: 56.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final selected = _currentIndex == index;
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: ChoiceChip(
                      label: Text(
                        _categories[index],
                        style: TextStyle(color: selected ? PBMCTheme.cardColor : Colors.white, fontSize: 12.sp),
                      ),
                      selected: selected,
                      onSelected: (s) => setState(() => _currentIndex = s ? index : 0),
                      selectedColor: Colors.white,
                      backgroundColor: Colors.white.withOpacity(0.12),
                      shape: StadiumBorder(side: BorderSide(color: Colors.white.withOpacity(0.35), width: 1.w)),
                    ),
                  );
                },
              ),
            ),

            // Product Grid
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 16.w,
                    mainAxisSpacing: 16.h,
                  ),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    return _buildModernProductCard(product);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _CartBar(
        total: _cartTotal,
        onCheckout: _cartItems.isEmpty
            ? null
            : () async {
                // Go straight to checkout screen
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MarketplaceCheckout(
                      cartItems: List<Map<String, dynamic>>.from(_cartItems),
                      totalAmount: _cartTotal,
                      prefilledAddress: null,
                    ),
                  ),
                );
                if (mounted) {
                  // Reload cart after returning (it will be cleared on success)
                  _loadCart();
                }
              },
      ),
    );
  }

  bool _searchFilter(Map<String, dynamic> p) {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    return p['name'].toString().toLowerCase().contains(q) ||
        p['category'].toString().toLowerCase().contains(q) ||
        p['description'].toString().toLowerCase().contains(q);
  }

  Widget _buildModernProductCard(Map<String, dynamic> product) {
    return GestureDetector(
      onTap: () => _showProductDetails(product),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.08), blurRadius: 12.r, offset: Offset(0, 4.h)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
                    child: Image.network(
                      product['image'],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.black12,
                        child: const Center(child: Icon(Icons.broken_image_outlined, size: 42, color: Colors.black38)),
                      ),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: Colors.black12,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        );
                      },
                    ),
                  ),
                  // Organic badge
                  if (product['organic'] == true)
                    Positioned(
                      left: 8.w,
                      top: 8.h,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(color: const Color(0x2200C853), borderRadius: BorderRadius.circular(10.r)),
                        child: Row(
                          children: [
                            const Icon(Icons.eco, size: 14, color: Color(0xFF00C853)),
                            SizedBox(width: 4.w),
                            const Text('Organic', style: TextStyle(color: Color(0xFF00C853), fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Info
            Padding(
              padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'],
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16.w),
                      SizedBox(width: 4.w),
                      Text('${product['rating']}', style: TextStyle(color: Colors.black54, fontSize: 12.sp)),
                      const Spacer(),
                      Text(
                        _formatPrice(product['price']),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp, color: PBMCTheme.primaryColor),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _addToCart(product),
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text('Add'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(dynamic price) {
    if (price is num) return 'Rs ${price.toStringAsFixed(0)}';
    final s = price.toString();
    if (s.toLowerCase().contains('pkr') || s.toLowerCase().contains('rs')) return s.replaceAll('PKR', 'Rs');
    return 'Rs $s';
  }

  void _showProductDetails(Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(color: PBMCTheme.cardColor, borderRadius: BorderRadius.vertical(top: Radius.circular(24.r))),
          padding: EdgeInsets.all(16.w),
          child: Column(
            children: [
              Container(
                width: 60.w,
                height: 5.h,
                margin: EdgeInsets.only(bottom: 16.h),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(3.r)),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image
                      Container(
                        height: 220.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16.r),
                          image: DecorationImage(image: NetworkImage(product['image']), fit: BoxFit.cover),
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(product['name'], style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12.r)),
                            child: Row(
                              children: [
                                Icon(Icons.star, color: Colors.amber, size: 16.w),
                                SizedBox(width: 4.w),
                                Text('${product['rating']}', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Wrap(
                        spacing: 8.w,
                        children: [
                          _chip(product['category'], Colors.white.withOpacity(0.1), Colors.white70),
                          if (product['organic'] == true) _chip('ORGANIC', const Color.fromRGBO(0, 255, 0, 0.2), Colors.greenAccent),
                        ],
                      ),
                      SizedBox(height: 20.h),
                      Text(_formatPrice(product['price']), style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                      SizedBox(height: 20.h),
                      Text('Description', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w600, color: Colors.white)),
                      SizedBox(height: 8.h),
                      Text(product['description'], style: TextStyle(fontSize: 16.sp, color: Colors.white70, height: 1.5)),
                      SizedBox(height: 30.h),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _addToCart(product);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: PBMCTheme.primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                    elevation: 0,
                  ),
                  child: Text('Add to Cart', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8.r)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 12.sp)),
    );
  }

  void _showCart(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(color: PBMCTheme.cardColor, borderRadius: BorderRadius.vertical(top: Radius.circular(24.r))),
          padding: EdgeInsets.all(16.w),
          child: Column(
            children: [
              Container(width: 60.w, height: 5.h, margin: EdgeInsets.only(bottom: 16.h), decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(3.r))),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Text('Your Cart', style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              Expanded(
                child: _cartItems.isEmpty
                    ? const Center(child: Text('Your cart is empty', style: TextStyle(color: Colors.white70)))
                    : AnimatedList(
                        key: _cartListKey,
                        initialItemCount: _cartItems.length,
                        itemBuilder: (context, index, animation) {
                          final item = _cartItems[index];
                          return SlideTransition(
                            position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutQuart)),
                            child: _buildCartItem(item, index),
                          );
                        },
                      ),
              ),
              Column(
                children: [
                  Divider(color: Colors.white.withOpacity(0.2)),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total:', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                        Text('Rs ${_cartTotal.toStringAsFixed(0)}', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        // Navigate to the Stripe checkout screen
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MarketplaceCheckout(
                              cartItems: List<Map<String, dynamic>>.from(_cartItems),
                              totalAmount: _cartTotal,
                              prefilledAddress: null,
                            ),
                          ),
                        );
                        if (mounted) _loadCart();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: PBMCTheme.primaryColor,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                      ),
                      child: Text('Proceed to Checkout', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item, int index, {bool removedView = false}) {
    final qty = (item['quantity'] ?? 1) as int;
    final priceStr = _formatPrice(item['price']);
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12.r)),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8.r),
          child: Image.network(
            item['image'],
            width: 50.w,
            height: 50.w,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 50.w,
              height: 50.w,
              color: Colors.black12,
              child: const Icon(Icons.broken_image_outlined, color: Colors.white70),
            ),
          ),
        ),
        title: Text(item['name'], style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 16.sp)),
        subtitle: Text('$priceStr  ·  x$qty', style: TextStyle(color: Colors.white70, fontSize: 13.sp)),
        trailing: removedView
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.remove_circle_outline, size: 22.w, color: Colors.white70),
                    onPressed: () => _decQty(index),
                  ),
                  Text('$qty', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                  IconButton(
                    icon: Icon(Icons.add_circle_outline, size: 22.w, color: Colors.white70),
                    onPressed: () => _incQty(index),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white70, size: 20.w),
                    onPressed: () => _removeFromCart(index),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  final double total;
  final VoidCallback? onCheckout;

  const _CartBar({required this.total, required this.onCheckout});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), offset: const Offset(0, -2), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Cart Total', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 2.h),
                  Text('Rs ${total.toStringAsFixed(0)}'),
                ],
              ),
            ),
            SizedBox(
              height: 44.h,
              child: FilledButton.icon(
                onPressed: onCheckout,
                icon: const Icon(Icons.lock_outline),
                label: const Text('Checkout'),
                style: FilledButton.styleFrom(
                  backgroundColor: PBMCTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
