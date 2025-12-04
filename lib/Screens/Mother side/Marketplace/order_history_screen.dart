import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:pbmc/services/marketplace_service.dart';
import 'package:intl/intl.dart';
import 'order_tracking_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({Key? key}) : super(key: key);

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final MarketplaceService _service = MarketplaceService();

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return PBMCTheme.warningColor;
      case 'processing':
        return Colors.blue;
      case 'confirmed':
        return Colors.cyan;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return PBMCTheme.successColor;
      case 'cancelled':
        return PBMCTheme.errorColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.primaryColor,
        title: const Text('My Orders'),
      ),
      body: StreamBuilder<List<Order>>(
        stream: _service.getUserOrders().map(
          (list) => (list as List).cast<Order>(),
        ),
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
                    'Error loading orders',
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 100.sp,
                    color: PBMCTheme.textSecondary,
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'No orders yet',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Start shopping to place your first order',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      padding: EdgeInsets.symmetric(
                        horizontal: 32.w,
                        vertical: 12.h,
                      ),
                    ),
                    child: const Text('Start Shopping'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(16.w),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              return _buildOrderCard(orders[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(orderId: order.id),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Header
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PBMCTheme.primaryColor.withOpacity(0.8),
                    PBMCTheme.primaryDark.withOpacity(0.9),
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order ${order.orderId}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      if (order.createdAt != null)
                        Text(
                          DateFormat('MMM dd, yyyy').format(order.createdAt!),
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.sp,
                          ),
                        ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(order.status),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      order.statusDisplay,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Order Details
            Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Products
                  Text(
                    '${order.products.length} ${order.products.length > 1 ? 'Items' : 'Item'}',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ...order.products
                      .take(2)
                      .map(
                        (item) => Padding(
                          padding: EdgeInsets.only(bottom: 4.h),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 14.sp,
                                color: PBMCTheme.primaryLight,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  '${item.productName} x${item.quantity}',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    color: PBMCTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  if (order.products.length > 2)
                    Padding(
                      padding: EdgeInsets.only(left: 22.w, top: 4.h),
                      child: Text(
                        '+ ${order.products.length - 2} more ${order.products.length - 2 > 1 ? 'items' : 'item'}',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: PBMCTheme.primaryLight,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),

                  Divider(height: 20.h),

                  // Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Amount',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: PBMCTheme.textSecondary,
                        ),
                      ),
                      Text(
                        'PKR ${order.total.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: PBMCTheme.primaryLight,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 12.h),

                  // Track Order Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderTrackingScreen(orderId: order.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.location_searching),
                      label: const Text('Track Order'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PBMCTheme.primaryLight,
                        side: BorderSide(
                          color: PBMCTheme.primaryColor.withOpacity(0.5),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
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
}
