import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:pbmc/services/marketplace_service.dart';
import 'package:intl/intl.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;

  const OrderTrackingScreen({Key? key, required this.orderId})
    : super(key: key);

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final MarketplaceService _service = MarketplaceService();

  Future<void> _cancelOrder(Order order) async {
    if (order.status != 'pending') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only pending orders can be cancelled'),
          backgroundColor: PBMCTheme.warningColor,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order'),
        content: const Text('Are you sure you want to cancel this order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: PBMCTheme.errorColor),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _service.cancelOrder(widget.orderId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order cancelled successfully'),
              backgroundColor: PBMCTheme.successColor,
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.primaryColor,
        title: const Text('Track Order'),
      ),
      body: StreamBuilder<Order?>(
        stream: _service.trackOrder(widget.orderId).cast<Order?>(),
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
                    'Order not found',
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }

          final order = snapshot.data!;

          return ListView(
            padding: EdgeInsets.all(20.w),
            children: [
              // Order ID and Status
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  gradient: PBMCTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    Text(
                      'Order ${order.orderId}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        order.statusDisplay,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    if (order.createdAt != null)
                      Text(
                        DateFormat(
                          'MMM dd, yyyy • hh:mm a',
                        ).format(order.createdAt!),
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.sp,
                        ),
                      ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Order Timeline
              _buildOrderTimeline(order),

              SizedBox(height: 24.h),

              // Tracking Number
              if (order.trackingNumber != null) ...[
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: PBMCTheme.cardColor,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: PBMCTheme.primaryColor.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_shipping, color: PBMCTheme.primaryLight),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tracking Number',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: PBMCTheme.textSecondary,
                              ),
                            ),
                            Text(
                              order.trackingNumber!,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),
              ],

              // Products
              Text(
                'Order Items',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              SizedBox(height: 12.h),
              ...order.products.map((item) => _buildProductItem(item)),

              SizedBox(height: 24.h),

              // Shipping Address
              Text(
                'Shipping Address',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 18.sp,
                          color: PBMCTheme.primaryLight,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          order.shippingAddress.fullName,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Icon(
                          Icons.phone,
                          size: 18.sp,
                          color: PBMCTheme.primaryLight,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          order.shippingAddress.phone,
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: PBMCTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 18.sp,
                          color: PBMCTheme.primaryLight,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            '${order.shippingAddress.addressLine1}\n'
                            '${(order.shippingAddress.addressLine2 != null && order.shippingAddress.addressLine2!.isNotEmpty) ? '${order.shippingAddress.addressLine2}\n' : ''}'
                            '${order.shippingAddress.city}, ${order.shippingAddress.state} ${order.shippingAddress.postalCode}\n'
                            '${order.shippingAddress.country}',
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Payment Summary
              Text(
                'Payment Summary',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  children: [
                    _buildSummaryRow('Subtotal', order.subtotal),
                    SizedBox(height: 8.h),
                    _buildSummaryRow('Tax', order.tax),
                    SizedBox(height: 8.h),
                    _buildSummaryRow('Shipping', order.shippingCost),
                    if (order.discount > 0) ...[
                      SizedBox(height: 8.h),
                      _buildSummaryRow(
                        'Discount',
                        -order.discount,
                        isDiscount: true,
                      ),
                    ],
                    Divider(height: 20.h, thickness: 2),
                    _buildSummaryRow('Total', order.total, isTotal: true),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Icon(
                          Icons.payment,
                          size: 18.sp,
                          color: PBMCTheme.primaryLight,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          order.paymentMethod ?? 'Not specified',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: PBMCTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Cancel Order Button
              if (order.status == 'pending') ...[
                SizedBox(height: 24.h),
                OutlinedButton(
                  onPressed: () => _cancelOrder(order),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PBMCTheme.errorColor,
                    side: const BorderSide(color: PBMCTheme.errorColor),
                    minimumSize: Size(double.infinity, 50.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    'Cancel Order',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],

              SizedBox(height: 20.h),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrderTimeline(Order order) {
    final statuses = [
      {
        'status': 'pending',
        'icon': Icons.shopping_cart,
        'label': 'Order Placed',
      },
      {'status': 'processing', 'icon': Icons.inventory, 'label': 'Processing'},
      {'status': 'confirmed', 'icon': Icons.check_circle, 'label': 'Confirmed'},
      {'status': 'shipped', 'icon': Icons.local_shipping, 'label': 'Shipped'},
      {'status': 'delivered', 'icon': Icons.done_all, 'label': 'Delivered'},
    ];

    final currentIndex = statuses.indexWhere(
      (s) => s['status'] == order.status,
    );

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: PBMCTheme.cardColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        children: List.generate(statuses.length, (index) {
          final status = statuses[index];
          final isCompleted = index <= currentIndex;
          final isCurrent = index == currentIndex;

          return Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.h,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? PBMCTheme.primaryColor
                          : PBMCTheme.textSecondary.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      status['icon'] as IconData,
                      color: isCompleted
                          ? Colors.white
                          : PBMCTheme.textSecondary,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status['label'] as String,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isCompleted
                                ? PBMCTheme.textPrimary
                                : PBMCTheme.textSecondary,
                          ),
                        ),
                        if (isCurrent && order.updatedAt != null)
                          Text(
                            DateFormat(
                              'MMM dd, hh:mm a',
                            ).format(order.updatedAt!),
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isCompleted)
                    Icon(
                      Icons.check,
                      color: PBMCTheme.successColor,
                      size: 20.sp,
                    ),
                ],
              ),
              if (index < statuses.length - 1)
                Container(
                  margin: EdgeInsets.only(left: 20.w, top: 4.h, bottom: 4.h),
                  width: 2,
                  height: 30.h,
                  color: isCompleted
                      ? PBMCTheme.primaryColor
                      : PBMCTheme.textSecondary.withOpacity(0.2),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildProductItem(OrderProduct item) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: PBMCTheme.cardColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          if (item.productImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: Image.network(
                item.productImage!,
                width: 60.w,
                height: 60.h,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60.w,
                  height: 60.h,
                  color: PBMCTheme.primaryColor.withOpacity(0.2),
                  child: Icon(Icons.image, size: 30.sp),
                ),
              ),
            ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Qty: ${item.quantity}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: PBMCTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'PKR ${item.total.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: PBMCTheme.primaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    double amount, {
    bool isTotal = false,
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isTotal ? PBMCTheme.textPrimary : PBMCTheme.textSecondary,
            fontSize: isTotal ? 16.sp : 14.sp,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          'PKR ${amount.toStringAsFixed(0)}',
          style: TextStyle(
            color: isDiscount
                ? PBMCTheme.successColor
                : isTotal
                ? PBMCTheme.primaryLight
                : PBMCTheme.textPrimary,
            fontSize: isTotal ? 18.sp : 14.sp,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
