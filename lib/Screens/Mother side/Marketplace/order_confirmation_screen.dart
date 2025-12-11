import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:pbmc/services/marketplace_service.dart';
import 'package:pbmc/services/receipt_service.dart';
import 'package:pbmc/widgets/marketplace_components.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'order_tracking_screen.dart';
import 'marketplace_home.dart';

class OrderConfirmationScreen extends StatefulWidget {
  final String orderId;

  const OrderConfirmationScreen({Key? key, required this.orderId})
    : super(key: key);

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  final MarketplaceService _service = MarketplaceService();
  Order? _order;
  bool _isLoading = true;
  bool _showSuccessOverlay = true;
  bool _isDownloadingReceipt = false;
  bool _receiptDownloaded = false;
  String? _receiptError;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final orderDoc = await FirebaseFirestore.instance
          .collection('Orders')
          .doc(widget.orderId)
          .get();

      if (orderDoc.exists) {
        setState(() {
          _order = Order.fromFirestore(orderDoc);
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order not found'),
              backgroundColor: PBMCTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading order: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _downloadReceipt() async {
    if (_order == null) return;

    setState(() {
      _isDownloadingReceipt = true;
      _receiptError = null;
    });

    try {
      final path = await ReceiptService.generateMarketplaceReceipt(
        orderId: _order!.orderId,
        customerName: _order!.customer,
        customerEmail: _order!.customerEmail,
        customerPhone: _order!.customerPhone ?? 'N/A',
        products: _order!.products.map((p) => p.toMap()).toList(),
        subtotal: _order!.subtotal,
        tax: _order!.tax,
        shipping: _order!.shippingCost,
        discount: _order!.discount,
        total: _order!.total,
        paymentMethod: _order!.paymentMethod ?? 'Cash on Delivery',
        paymentStatus: _order!.paymentStatus,
        orderStatus: _order!.status,
        orderDate: _order!.createdAt ?? DateTime.now(),
        shippingAddress: _order!.shippingAddress.toMap(),
      );

      setState(() {
        _isDownloadingReceipt = false;
        if (path != null) {
          _receiptDownloaded = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Receipt saved: $path'),
              backgroundColor: PBMCTheme.successColor,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          _receiptError = 'Failed to generate receipt';
        }
      });
    } catch (e) {
      setState(() {
        _isDownloadingReceipt = false;
        _receiptError = 'Error: $e';
      });
    }
  }

  void _navigateToTracking() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(orderId: widget.orderId),
      ),
    );
  }

  void _continueShopping() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MarketplaceHome()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Prevent going back to checkout
        _continueShopping();
        return false;
      },
      child: Scaffold(
        backgroundColor: PBMCTheme.scaffoldBackground,
        body: Stack(
          children: [
            // Main content
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(color: PBMCTheme.primaryColor),
              )
            else if (_order != null)
              _buildOrderContent()
            else
              _buildErrorState(),

            // Success overlay
            if (_showSuccessOverlay && _order != null)
              MarketplaceComponents.animatedSuccessOverlay(
                message: 'Order Placed Successfully!',
                onComplete: () {
                  setState(() {
                    _showSuccessOverlay = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderContent() {
    if (_order == null) return const SizedBox.shrink();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            backgroundColor: PBMCTheme.primaryColor,
            title: const Text('Order Confirmation'),
            centerTitle: true,
            floating: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: _continueShopping,
            ),
          ),

          // Content
          SliverPadding(
            padding: EdgeInsets.all(20.w),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Success icon
                Center(
                  child: Container(
                    width: 80.w,
                    height: 80.w,
                    decoration: BoxDecoration(
                      color: PBMCTheme.successColor.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PBMCTheme.successColor,
                        width: 3,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 50.sp,
                      color: PBMCTheme.successColor,
                    ),
                  ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
                ),

                SizedBox(height: 16.h),

                // Thank you message
                Text(
                      'Thank You!',
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    )
                    .animate()
                    .fadeIn(duration: 300.ms, delay: 200.ms)
                    .slideY(begin: 0.1, end: 0),

                SizedBox(height: 8.h),

                Text(
                      'Your order has been placed successfully',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: PBMCTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    )
                    .animate()
                    .fadeIn(duration: 300.ms, delay: 300.ms)
                    .slideY(begin: 0.1, end: 0),

                SizedBox(height: 32.h),

                // Order Summary Card
                MarketplaceComponents.orderSummaryCard(order: _order!),

                SizedBox(height: 24.h),

                // Products Section
                Text(
                      'Order Items (${_order!.products.length})',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.textPrimary,
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 300.ms)
                    .slideX(begin: -0.1, end: 0),

                SizedBox(height: 12.h),

                SizedBox(
                  height: 180.h,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _order!.products.length,
                    itemBuilder: (context, index) {
                      return MarketplaceComponents.productMiniCard(
                        product: _order!.products[index],
                      );
                    },
                  ),
                ),

                SizedBox(height: 24.h),

                // Delivery Information
                _buildSectionCard(
                  title: 'Delivery Information',
                  icon: Icons.local_shipping_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Name', _order!.shippingAddress.fullName),
                      SizedBox(height: 8.h),
                      _buildInfoRow('Phone', _order!.shippingAddress.phone),
                      SizedBox(height: 8.h),
                      _buildInfoRow(
                        'Address',
                        '${_order!.shippingAddress.addressLine1}\n'
                            '${_order!.shippingAddress.addressLine2 ?? ''}\n'
                            '${_order!.shippingAddress.city}, ${_order!.shippingAddress.state}\n'
                            '${_order!.shippingAddress.postalCode}, ${_order!.shippingAddress.country}',
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 16.h),

                // Payment Summary
                MarketplaceComponents.priceBreakdownCard(
                  subtotal: _order!.subtotal,
                  tax: _order!.tax,
                  shipping: _order!.shippingCost,
                  discount: _order!.discount,
                  total: _order!.total,
                ),

                SizedBox(height: 24.h),

                // Delivery Timeline
                _buildSectionCard(
                  title: 'Order Timeline',
                  icon: Icons.access_time_rounded,
                  child: MarketplaceComponents.deliveryTimeline(
                    status: _order!.status,
                    createdAt: _order!.createdAt ?? DateTime.now(),
                    deliveredAt: _order!.deliveredAt,
                  ),
                ),

                SizedBox(height: 32.h),

                // Action Buttons
                MarketplaceComponents.receiptDownloadButton(
                  onPressed: _downloadReceipt,
                  isDownloading: _isDownloadingReceipt,
                  isDownloaded: _receiptDownloaded,
                  errorMessage: _receiptError,
                ),

                SizedBox(height: 12.h),

                ElevatedButton.icon(
                  onPressed: _navigateToTracking,
                  icon: Icon(Icons.location_on_rounded, size: 20.sp),
                  label: const Text('Track Order'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.infoColor,
                    foregroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 50.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        PBMCTheme.mediumRadius as double,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                OutlinedButton.icon(
                  onPressed: _continueShopping,
                  icon: Icon(Icons.shopping_bag_rounded, size: 20.sp),
                  label: const Text('Continue Shopping'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PBMCTheme.primaryColor,
                    side: BorderSide(color: PBMCTheme.primaryColor, width: 2),
                    minimumSize: Size(double.infinity, 50.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        PBMCTheme.mediumRadius as double,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 24.h),

                // What's Next Section
                PBMCTheme.modernCard(
                  gradient: PBMCTheme.cardGradient,
                  child: Padding(
                    padding: EdgeInsets.all(20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: PBMCTheme.infoColor,
                              size: 20.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              'What\'s Next?',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        _buildInfoBullet(
                          'We\'ve sent you an email confirmation',
                        ),
                        _buildInfoBullet(
                          'Your order will be processed within 2-3 hours',
                        ),
                        _buildInfoBullet(
                          'Track your order status in real-time',
                        ),
                        _buildInfoBullet(
                          'Expected delivery: 3-5 business days',
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 24.h),

                // Support section
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Need Help?',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: PBMCTheme.textSecondary,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      TextButton.icon(
                        onPressed: () {
                          // TODO: Implement support chat
                        },
                        icon: Icon(Icons.support_agent_rounded, size: 18.sp),
                        label: const Text('Contact Support'),
                        style: TextButton.styleFrom(
                          foregroundColor: PBMCTheme.primaryLight,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 20.h),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return PBMCTheme.modernCard(
      gradient: PBMCTheme.cardGradient,
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: PBMCTheme.primaryLight, size: 20.sp),
                SizedBox(width: 8.w),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            child,
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80.w,
          child: Text(
            '$label:',
            style: TextStyle(fontSize: 13.sp, color: PBMCTheme.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBullet(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 6.h),
            child: Container(
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                color: PBMCTheme.primaryLight,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.sp, color: PBMCTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 80.sp,
            color: PBMCTheme.errorColor,
          ),
          SizedBox(height: 16.h),
          Text(
            'Order Not Found',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: PBMCTheme.textPrimary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Unable to load order details',
            style: TextStyle(fontSize: 14.sp, color: PBMCTheme.textSecondary),
          ),
          SizedBox(height: 24.h),
          ElevatedButton(
            onPressed: _continueShopping,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
            ),
            child: const Text('Go to Marketplace'),
          ),
        ],
      ),
    );
  }
}
