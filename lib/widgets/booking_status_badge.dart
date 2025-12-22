import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../model/booking_request_model.dart';

class BookingStatusBadge extends StatefulWidget {
  final BookingStatus status;
  final bool animate;

  const BookingStatusBadge({
    Key? key,
    required this.status,
    this.animate = true,
  }) : super(key: key);

  @override
  State<BookingStatusBadge> createState() => _BookingStatusBadgeState();
}

class _BookingStatusBadgeState extends State<BookingStatusBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    if (widget.animate) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getStatusColor() {
    switch (widget.status) {
      case BookingStatus.pending:
        return Colors.orange;
      case BookingStatus.accepted:
        return Colors.green;
      case BookingStatus.rejected:
        return Colors.red;
      case BookingStatus.cancelled:
        return Colors.red.shade700;
      case BookingStatus.completed:
        return Colors.blue;
    }
  }

  IconData _getStatusIcon() {
    switch (widget.status) {
      case BookingStatus.pending:
        return Icons.pending_outlined;
      case BookingStatus.accepted:
        return Icons.check_circle_outline;
      case BookingStatus.rejected:
        return Icons.cancel_outlined;
      case BookingStatus.cancelled:
        return Icons.close_outlined;
      case BookingStatus.completed:
        return Icons.done_all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();

    return ScaleTransition(
      scale: widget.animate ? _scaleAnimation : AlwaysStoppedAnimation(1.0),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getStatusIcon(), color: color, size: 16.r),
            SizedBox(width: 6.w),
            Text(
              widget.status.displayName.toUpperCase(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12.sp,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
