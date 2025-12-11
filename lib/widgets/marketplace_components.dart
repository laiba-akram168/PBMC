import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/model/marketplace_models.dart';
import 'package:intl/intl.dart';

/// Marketplace-specific reusable components
class MarketplaceComponents {
  /// Animated success overlay with celebration effects
  static Widget animatedSuccessOverlay({
    required VoidCallback onComplete,
    String message = 'Order Placed Successfully!',
  }) {
    return _AnimatedSuccessOverlay(message: message, onComplete: onComplete);
  }

  /// Order summary card with glassmorphic design
  static Widget orderSummaryCard({
    required Order order,
    bool showCopyButton = true,
  }) {
    return _OrderSummaryCard(order: order, showCopyButton: showCopyButton);
  }

  /// Product mini card for order confirmation
  static Widget productMiniCard({
    required OrderProduct product,
    VoidCallback? onTap,
  }) {
    return _ProductMiniCard(product: product, onTap: onTap);
  }

  /// Receipt download button with progress states
  static Widget receiptDownloadButton({
    required VoidCallback onPressed,
    required bool isDownloading,
    required bool isDownloaded,
    String? errorMessage,
  }) {
    return _ReceiptDownloadButton(
      onPressed: onPressed,
      isDownloading: isDownloading,
      isDownloaded: isDownloaded,
      errorMessage: errorMessage,
    );
  }

  /// Delivery timeline widget
  static Widget deliveryTimeline({
    required String status,
    required DateTime createdAt,
    DateTime? deliveredAt,
  }) {
    return _DeliveryTimeline(
      status: status,
      createdAt: createdAt,
      deliveredAt: deliveredAt,
    );
  }

  /// Price breakdown card with expansion
  static Widget priceBreakdownCard({
    required double subtotal,
    required double tax,
    required double shipping,
    required double discount,
    required double total,
  }) {
    return _PriceBreakdownCard(
      subtotal: subtotal,
      tax: tax,
      shipping: shipping,
      discount: discount,
      total: total,
    );
  }
}

// ============= ANIMATED SUCCESS OVERLAY =============

class _AnimatedSuccessOverlay extends StatefulWidget {
  final String message;
  final VoidCallback onComplete;

  const _AnimatedSuccessOverlay({
    required this.message,
    required this.onComplete,
  });

  @override
  State<_AnimatedSuccessOverlay> createState() =>
      __AnimatedSuccessOverlayState();
}

class __AnimatedSuccessOverlayState extends State<_AnimatedSuccessOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _controller.forward();

    // Auto-dismiss after animation
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PBMCTheme.primaryColor.withOpacity(0.95),
              PBMCTheme.primaryDark.withOpacity(0.98),
            ],
          ),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Success checkmark with animation
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 120.w,
                    height: 120.w,
                    decoration: BoxDecoration(
                      color: PBMCTheme.successColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: PBMCTheme.successColor.withOpacity(0.5),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 70.sp,
                      color: Colors.white,
                    ),
                  ),
                ),

                SizedBox(height: 30.h),

                // Success message
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      Text(
                        widget.message,
                        style: TextStyle(
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Redirecting...',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ).animate().shimmer(duration: 1500.ms, color: Colors.white24),
          ),
        ),
      ),
    );
  }
}

// ============= ORDER SUMMARY CARD =============

class _OrderSummaryCard extends StatelessWidget {
  final Order order;
  final bool showCopyButton;

  const _OrderSummaryCard({required this.order, required this.showCopyButton});

  @override
  Widget build(BuildContext context) {
    final deliveryDate = (order.createdAt ?? DateTime.now()).add(const Duration(days: 4));

    return PBMCTheme.modernCard(
      gradient: PBMCTheme.cardGradient,
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order number with copy button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order Number',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: PBMCTheme.textSecondary,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        order.orderId,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: PBMCTheme.primaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showCopyButton)
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.orderId));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Order ID copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.copy_rounded,
                      color: PBMCTheme.primaryLight,
                      size: 20.sp,
                    ),
                  ),
              ],
            ),

            SizedBox(height: 20.h),

            // Order date
            _buildInfoRow(
              icon: Icons.calendar_today_rounded,
              label: 'Order Date',
              value: DateFormat(
                'MMM dd, yyyy',
              ).format(order.createdAt ?? DateTime.now()),
            ),

            SizedBox(height: 12.h),

            // Estimated delivery
            _buildInfoRow(
              icon: Icons.local_shipping_rounded,
              label: 'Estimated Delivery',
              value: DateFormat('MMM dd, yyyy').format(deliveryDate!),
            ),

            SizedBox(height: 12.h),

            // Status badge
            _buildInfoRow(
              icon: Icons.info_outline_rounded,
              label: 'Status',
              value: '',
              trailing: _StatusBadge(status: order.status),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18.sp, color: PBMCTheme.primaryLight),
        SizedBox(width: 8.w),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 14.sp, color: PBMCTheme.textSecondary),
        ),
        if (value.isNotEmpty)
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.textPrimary,
              ),
            ),
          ),
        if (trailing != null) trailing,
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  Color _getStatusColor() {
    switch (status.toLowerCase()) {
      case 'delivered':
        return PBMCTheme.successColor;
      case 'shipped':
        return PBMCTheme.infoColor;
      case 'processing':
        return PBMCTheme.warningColor;
      case 'cancelled':
      case 'refunded':
        return PBMCTheme.errorColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: _getStatusColor().withOpacity(0.2),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: _getStatusColor(), width: 1),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.bold,
          color: _getStatusColor(),
        ),
      ),
    );
  }
}

// ============= PRODUCT MINI CARD =============

class _ProductMiniCard extends StatelessWidget {
  final OrderProduct product;
  final VoidCallback? onTap;

  const _ProductMiniCard({required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160.w,
        margin: EdgeInsets.only(right: 12.w),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          borderRadius: BorderRadius.circular(PBMCTheme.mediumRadius as double),
          border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image with quantity badge
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: CachedNetworkImage(
                    imageUrl: product.productImage ?? '',
                    width: double.infinity,
                    height: 100.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: PBMCTheme.primaryColor.withOpacity(0.1),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: PBMCTheme.primaryColor,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: PBMCTheme.primaryColor.withOpacity(0.1),
                      child: Icon(
                        Icons.image_not_supported,
                        color: PBMCTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
                // Quantity badge
                Positioned(
                  top: 8.h,
                  right: 8.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: PBMCTheme.primaryColor,
                      borderRadius: BorderRadius.circular(12.r),
                      boxShadow: [
                        BoxShadow(color: Colors.black26, blurRadius: 4),
                      ],
                    ),
                    child: Text(
                      'x${product.quantity}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 8.h),

            // Product name
            Text(
              product.productName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.textPrimary,
              ),
            ),

            const Spacer(),

            // Price
            Text(
              'PKR ${product.total.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.primaryLight,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9));
  }
}

// ============= RECEIPT DOWNLOAD BUTTON =============

class _ReceiptDownloadButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isDownloading;
  final bool isDownloaded;
  final String? errorMessage;

  const _ReceiptDownloadButton({
    required this.onPressed,
    required this.isDownloading,
    required this.isDownloaded,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String label;
    Color color;

    if (isDownloaded) {
      icon = Icons.check_circle_rounded;
      label = 'Receipt Downloaded';
      color = PBMCTheme.successColor;
    } else if (errorMessage != null) {
      icon = Icons.error_outline_rounded;
      label = 'Retry Download';
      color = PBMCTheme.errorColor;
    } else {
      icon = Icons.download_rounded;
      label = 'Download Receipt';
      color = PBMCTheme.primaryColor;
    }

    return ElevatedButton.icon(
      onPressed: isDownloading ? null : onPressed,
      icon: isDownloading
          ? SizedBox(
              width: 20.w,
              height: 20.w,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon, size: 20.sp),
      label: Text(isDownloading ? 'Generating...' : label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: Size(double.infinity, 50.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PBMCTheme.mediumRadius as double),
        ),
      ),
    );
  }
}

// ============= DELIVERY TIMELINE =============

class _DeliveryTimeline extends StatelessWidget {
  final String status;
  final DateTime createdAt;
  final DateTime? deliveredAt;

  const _DeliveryTimeline({
    required this.status,
    required this.createdAt,
    this.deliveredAt,
  });

  List<TimelineStep> _getSteps() {
    final now = DateTime.now();
    final estimatedProcessing = createdAt.add(const Duration(hours: 2));
    final estimatedShipping = createdAt.add(const Duration(days: 1));
    final estimatedDelivery = createdAt.add(const Duration(days: 4));

    return [
      TimelineStep(
        title: 'Order Placed',
        subtitle: DateFormat('MMM dd, hh:mm a').format(createdAt),
        icon: Icons.shopping_bag_rounded,
        isCompleted: true,
        timestamp: createdAt,
      ),
      TimelineStep(
        title: 'Processing',
        subtitle: status == 'processing' || status == 'confirmed'
            ? 'In progress'
            : DateFormat('MMM dd, hh:mm a').format(estimatedProcessing),
        icon: Icons.settings_rounded,
        isCompleted: [
          'processing',
          'confirmed',
          'shipped',
          'delivered',
        ].contains(status.toLowerCase()),
        timestamp: estimatedProcessing,
      ),
      TimelineStep(
        title: 'Shipped',
        subtitle: status == 'shipped'
            ? 'On the way'
            : DateFormat('MMM dd').format(estimatedShipping),
        icon: Icons.local_shipping_rounded,
        isCompleted: ['shipped', 'delivered'].contains(status.toLowerCase()),
        timestamp: estimatedShipping,
      ),
      TimelineStep(
        title: 'Delivered',
        subtitle: status == 'delivered'
            ? DateFormat('MMM dd, hh:mm a').format(deliveredAt ?? now)
            : DateFormat('MMM dd').format(estimatedDelivery),
        icon: Icons.check_circle_rounded,
        isCompleted: status.toLowerCase() == 'delivered',
        timestamp: deliveredAt ?? estimatedDelivery,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _getSteps();

    return Column(
      children: List.generate(steps.length, (index) {
        final step = steps[index];
        final isLast = index == steps.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline dot and line
            Column(
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: step.isCompleted
                        ? PBMCTheme.successColor
                        : PBMCTheme.cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: step.isCompleted
                          ? PBMCTheme.successColor
                          : PBMCTheme.textSecondary,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    step.icon,
                    size: 20.sp,
                    color: step.isCompleted
                        ? Colors.white
                        : PBMCTheme.textSecondary,
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 40.h,
                    color: step.isCompleted
                        ? PBMCTheme.successColor.withOpacity(0.5)
                        : PBMCTheme.textSecondary.withOpacity(0.3),
                  ),
              ],
            ),

            SizedBox(width: 16.w),

            // Step details
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: step.isCompleted
                            ? PBMCTheme.textPrimary
                            : PBMCTheme.textSecondary,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      step.subtitle,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: PBMCTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class TimelineStep {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isCompleted;
  final DateTime timestamp;

  TimelineStep({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isCompleted,
    required this.timestamp,
  });
}

// ============= PRICE BREAKDOWN CARD =============

class _PriceBreakdownCard extends StatefulWidget {
  final double subtotal;
  final double tax;
  final double shipping;
  final double discount;
  final double total;

  const _PriceBreakdownCard({
    required this.subtotal,
    required this.tax,
    required this.shipping,
    required this.discount,
    required this.total,
  });

  @override
  State<_PriceBreakdownCard> createState() => __PriceBreakdownCardState();
}

class __PriceBreakdownCardState extends State<_PriceBreakdownCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return PBMCTheme.modernCard(
      gradient: PBMCTheme.cardGradient,
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Payment Summary',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      'PKR ${widget.total.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.primaryLight,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: PBMCTheme.textSecondary,
                    ),
                  ],
                ),
              ],
            ),

            // Expandable details
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                children: [
                  SizedBox(height: 16.h),
                  _buildPriceRow('Subtotal', widget.subtotal),
                  SizedBox(height: 8.h),
                  _buildPriceRow('Tax (8%)', widget.tax),
                  SizedBox(height: 8.h),
                  _buildPriceRow('Shipping', widget.shipping),
                  if (widget.discount > 0) ...[
                    SizedBox(height: 8.h),
                    _buildPriceRow(
                      'Discount',
                      -widget.discount,
                      color: PBMCTheme.successColor,
                    ),
                  ],
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    child: Divider(
                      color: PBMCTheme.primaryColor.withOpacity(0.3),
                      thickness: 1,
                    ),
                  ),
                  _buildPriceRow('Total', widget.total, isTotal: true),
                ],
              ),
              crossFadeState: _isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    double amount, {
    bool isTotal = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16.sp : 14.sp,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color:
                color ??
                (isTotal ? PBMCTheme.textPrimary : PBMCTheme.textSecondary),
          ),
        ),
        Text(
          'PKR ${amount.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: isTotal ? 18.sp : 14.sp,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color:
                color ??
                (isTotal ? PBMCTheme.primaryLight : PBMCTheme.textPrimary),
          ),
        ),
      ],
    );
  }
}
