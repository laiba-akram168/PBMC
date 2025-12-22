import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../model/booking_request_model.dart';
import '../../../services/caretaker_booking_repository.dart';
import '../../../widgets/booking_request_card.dart';
import '../../../widgets/booking_skeleton_loader.dart';
import '../../../utils/audio_calling.dart';
import 'mother_caretaker_chat_screen.dart';
import 'caretaker_feedback_screen.dart';
// import '../../../widgets/audio_call_page.dart'; // No such file, use AudioCallingScreen from utils/audio_calling.dart

class MyCaretakerBookingsScreen extends StatefulWidget {
  const MyCaretakerBookingsScreen({Key? key}) : super(key: key);

  @override
  State<MyCaretakerBookingsScreen> createState() =>
      _MyCaretakerBookingsScreenState();
}

class _MyCaretakerBookingsScreenState extends State<MyCaretakerBookingsScreen> {
  final CaretakerBookingRepository _repository = CaretakerBookingRepository();
  String selectedStatus = 'all';

  final List<String> cancellationReasons = [
    'Late coming',
    'Not working well',
    'Rude behavior',
    'Poor service quality',
    'Changed mind',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final motherUid = currentUser?.uid ?? '';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [PBMCTheme.cardColor, PBMCTheme.primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          // Status Filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Row(
              children: [
                _buildStatusChip('All', 'all'),
                SizedBox(width: 8.w),
                _buildStatusChip('Pending', 'pending'),
                SizedBox(width: 8.w),
                _buildStatusChip('Accepted', 'accepted'),
                SizedBox(width: 8.w),
                _buildStatusChip('Rejected', 'rejected'),
                SizedBox(width: 8.w),
                _buildStatusChip('Cancelled', 'cancelled'),
              ],
            ),
          ),
          // Bookings List
          Expanded(
            child: StreamBuilder<List<BookingRequestModel>>(
              stream: _repository.streamMotherBookings(motherUid),
              builder: (context, snapshot) {
                // Loading state
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    itemCount: 3,
                    itemBuilder: (context, index) =>
                        BookingSkeletonLoader(isMotherView: true),
                  );
                }

                // Error state
                if (snapshot.hasError) {
                  print('Bookings Error: ${snapshot.error}');
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 50.r,
                          color: Colors.red,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Error loading bookings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          '${snapshot.error}',
                          style: TextStyle(
                            color: Colors.red.shade300,
                            fontSize: 10.sp,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                final allBookings = snapshot.data ?? [];

                // Filter by selected status (in-memory filtering)
                final filteredBookings = selectedStatus == 'all'
                    ? allBookings
                    : allBookings
                          .where(
                            (booking) => booking.status.name == selectedStatus,
                          )
                          .toList();

                // Empty state
                if (filteredBookings.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 60.r,
                          color: Colors.white24,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          selectedStatus == 'all'
                              ? 'No bookings found'
                              : 'No $selectedStatus bookings',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16.sp,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Booking list
                return ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  itemCount: filteredBookings.length,
                  itemBuilder: (context, index) {
                    final booking = filteredBookings[index];
                    return BookingRequestCard(
                      booking: booking,
                      isMotherView: true,
                      onChat: booking.canChat
                          ? () => _navigateToChat(booking)
                          : null,
                      onCall: booking.canCall
                          ? () => _initiateAudioCall(booking)
                          : null,
                      onCancel: booking.canCancel
                          ? () => _showCancelDialog(booking)
                          : null,
                      onFeedback: booking.canFeedback
                          ? () => _navigateToFeedback(booking)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String label, String value) {
    final isSelected = selectedStatus == value;
    return GestureDetector(
      onTap: () => setState(() => selectedStatus = value),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected
              ? PBMCTheme.secondaryColor
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected ? PBMCTheme.secondaryColor : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13.sp,
          ),
        ),
      ),
    );
  }

  void _navigateToChat(BookingRequestModel booking) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MotherCaretakerChatScreen(
          caretakerUid: booking.caretakerUid,
          caretakerName: booking.caretakerName,
          caretakerProfileUrl: '',
        ),
      ),
    );
  }

  void _initiateAudioCall(BookingRequestModel booking) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final callId =
        '${booking.motherUid}_${booking.caretakerUid}_${DateTime.now().millisecondsSinceEpoch}';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AudioCallingScreen(
          roomId: callId,
          userId: currentUser.uid,
          userName: booking.motherName,
        ),
      ),
    );
  }

  void _showCancelDialog(BookingRequestModel booking) {
    String? selectedReason;
    final customReasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: PBMCTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            'Cancel Booking',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18.sp,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Please select a reason for cancellation:',
                  style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                ),
                SizedBox(height: 16.h),
                ...cancellationReasons.map((reason) {
                  return RadioListTile<String>(
                    title: Text(
                      reason,
                      style: TextStyle(color: Colors.white, fontSize: 13.sp),
                    ),
                    value: reason,
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() => selectedReason = value);
                    },
                    activeColor: PBMCTheme.secondaryColor,
                  );
                }).toList(),
                if (selectedReason == 'Other') ...[
                  SizedBox(height: 12.h),
                  TextField(
                    controller: customReasonController,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Enter custom reason',
                      hintStyle: TextStyle(color: Colors.white38),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: PBMCTheme.secondaryColor),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    maxLines: 2,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                if (selectedReason == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please select a reason'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }

                final finalReason = selectedReason == 'Other'
                    ? customReasonController.text.trim()
                    : selectedReason!;

                if (finalReason.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please provide a reason'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                await _cancelBooking(booking.id, finalReason);
              },
              child: Text(
                'Confirm Cancel',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelBooking(String bookingId, String reason) async {
    try {
      await _repository.cancelBooking(bookingId, reason);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking cancelled successfully'),
            backgroundColor: PBMCTheme.secondaryColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to cancel booking: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _navigateToFeedback(BookingRequestModel booking) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CaretakerFeedbackScreen(
          bookingId: booking.id,
          caretakerUid: booking.caretakerUid,
          caretakerName: booking.caretakerName,
        ),
      ),
    );
  }
}
