import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../model/booking_request_model.dart';
import '../constants/pbmc_theme.dart';
import 'booking_status_badge.dart';

class BookingRequestCard extends StatefulWidget {
  final BookingRequestModel booking;
  final bool isMotherView;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onCancel;
  final VoidCallback? onChat;
  final VoidCallback? onCall;
  final VoidCallback? onFeedback;

  const BookingRequestCard({
    Key? key,
    required this.booking,
    required this.isMotherView,
    this.onTap,
    this.onAccept,
    this.onReject,
    this.onCancel,
    this.onChat,
    this.onCall,
    this.onFeedback,
  }) : super(key: key);

  @override
  State<BookingRequestCard> createState() => _BookingRequestCardState();
}

class _BookingRequestCardState extends State<BookingRequestCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.isMotherView
        ? widget.booking.caretakerName
        : widget.booking.motherName;

    final theme = widget.isMotherView
        ? PBMCTheme.secondaryColor
        : PBMCTheme.caretakerPrimary;

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: EdgeInsets.only(bottom: 16.h),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(16.r),
              child: Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: widget.isMotherView
                      ? Colors.white
                      : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: widget.isMotherView
                        ? theme.withOpacity(0.2)
                        : Colors.white24,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(displayName, theme),
                    SizedBox(height: 12.h),
                    _buildDateInfo(),
                    SizedBox(height: 12.h),
                    _buildServices(),
                    SizedBox(height: 12.h),
                    _buildTotalAmount(theme),
                    if (widget.booking.cancellationReason != null) ...[
                      SizedBox(height: 12.h),
                      _buildCancellationReason(),
                    ],
                    if (_shouldShowActions()) ...[
                      SizedBox(height: 16.h),
                      _buildActions(theme),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String name, Color theme) {
    // Always use a dark color for text for visibility
    final textColor = widget.isMotherView ? Colors.black87 : Colors.white;

    return Row(
      children: [
        CircleAvatar(
          radius: 24.r,
          backgroundColor: theme.withOpacity(0.2),
          child: Icon(Icons.person, color: theme, size: 24.r),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                DateFormat(
                  'dd MMM yyyy, HH:mm',
                ).format(widget.booking.createdAt),
                style: TextStyle(
                  color: textColor.withOpacity(0.6),
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
        BookingStatusBadge(status: widget.booking.status),
      ],
    );
  }

  Widget _buildDateInfo() {
    final textColor = widget.isMotherView ? Colors.black54 : Colors.white70;

    return Row(
      children: [
        Icon(Icons.calendar_today, color: textColor, size: 16.r),
        SizedBox(width: 8.w),
        Text(
          'Requested on ${DateFormat('dd MMM yyyy').format(widget.booking.createdAt)}',
          style: TextStyle(color: textColor, fontSize: 13.sp),
        ),
      ],
    );
  }

  Widget _buildServices() {
    final textColor = widget.isMotherView ? Colors.black87 : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Services:',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 13.sp,
          ),
        ),
        SizedBox(height: 8.h),
        ...widget.booking.services.map((service) {
          return Padding(
            padding: EdgeInsets.only(left: 8.w, bottom: 4.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '• ${service.serviceName}',
                    style: TextStyle(
                      color: textColor.withOpacity(0.8),
                      fontSize: 12.sp,
                    ),
                  ),
                ),
                Text(
                  'PKR ${service.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildTotalAmount(Color theme) {
    final textColor = widget.isMotherView ? Colors.black87 : Colors.white;

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: theme.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: theme.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total Amount:',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 14.sp,
            ),
          ),
          Text(
            'PKR ${widget.booking.totalAmount.toStringAsFixed(0)}',
            style: TextStyle(
              color: theme,
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancellationReason() {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.red, size: 16.r),
              SizedBox(width: 8.w),
              Text(
                'Cancellation Reason:',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            widget.booking.cancellationReason!,
            style: TextStyle(color: Colors.red.shade700, fontSize: 12.sp),
          ),
        ],
      ),
    );
  }

  bool _shouldShowActions() {
    if (widget.booking.isPending && !widget.isMotherView) {
      return true; // Show accept/reject for caretaker
    }
    if ((widget.booking.isPending || widget.booking.isAccepted) &&
        widget.isMotherView) {
      return true; // Show cancel for mother
    }
    if (widget.booking.isAccepted) {
      return true; // Show chat/call/feedback
    }
    return false;
  }

  Widget _buildActions(Color theme) {
    if (widget.booking.isPending && !widget.isMotherView) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: widget.onAccept,
              icon: const Icon(Icons.check, color: Colors.white),
              label: const Text(
                'Accept',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: widget.onReject,
              icon: const Icon(Icons.close, color: Colors.red),
              label: const Text('Decline', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        if (widget.booking.isAccepted) ...[
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.onChat,
                  icon: Icon(Icons.chat, size: 18.r, color: Colors.white),
                  label: const Text(
                    'Chat',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4BA869),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.onCall,
                  icon: Icon(Icons.phone, size: 18.r, color: Colors.white),
                  label: const Text(
                    'Call',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
        ],
        if (widget.booking.canCancel && widget.isMotherView)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.onCancel,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.withOpacity(0.7),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              child: const Text('Cancel Booking'),
            ),
          ),
        if (widget.booking.canFeedback) ...[
          SizedBox(height: 8.h),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: widget.onFeedback,
              icon: Icon(Icons.rate_review, size: 18.r),
              label: const Text('Leave Feedback'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: theme),
                foregroundColor: theme,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
