import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/utils/caretaker_data_validator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../constants/pbmc_theme.dart';
import 'mother_caretaker_chat_screen.dart';
import 'caretaker_feedback_screen.dart';

class MyCaretakerBookingsScreen extends StatefulWidget {
  const MyCaretakerBookingsScreen({Key? key}) : super(key: key);

  @override
  State<MyCaretakerBookingsScreen> createState() =>
      _MyCaretakerBookingsScreenState();
}

class _MyCaretakerBookingsScreenState extends State<MyCaretakerBookingsScreen> {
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
            child: StreamBuilder<QuerySnapshot>(
              stream: _getBookingsStream(motherUid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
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

                final docs = snapshot.data?.docs ?? [];

                // Filter by selected status
                final filteredDocs = docs.where((doc) {
                  if (selectedStatus == 'all') return true;
                  final booking = doc.data() as Map<String, dynamic>;
                  return booking['status'] == selectedStatus;
                }).toList();

                // Sort by createdAt descending
                filteredDocs.sort((a, b) {
                  final aTime =
                      (a.data() as Map<String, dynamic>)['createdAt']
                          as Timestamp?;
                  final bTime =
                      (b.data() as Map<String, dynamic>)['createdAt']
                          as Timestamp?;
                  return (bTime?.toDate() ?? DateTime.now()).compareTo(
                    aTime?.toDate() ?? DateTime.now(),
                  );
                });

                if (filteredDocs.isEmpty) {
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
                          'No bookings found',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16.sp,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final booking =
                        filteredDocs[index].data() as Map<String, dynamic>;
                    final bookingId = filteredDocs[index].id;
                    return _buildBookingCard(context, booking, bookingId);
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

  Widget _buildBookingCard(
    BuildContext context,
    Map<String, dynamic> booking,
    String bookingId,
  ) {
    final caretakerName = booking['caretakerName'] ?? '-';
    final caretakerId = booking['caretakerUid'] ?? '';
    final totalAmount = booking['totalAmount'] ?? 0;
    final status = booking['status'] ?? 'pending';
    final services = (booking['services'] as List?) ?? [];
    final createdAt = (booking['createdAt'] as Timestamp?)?.toDate();
    final cancellationReason = booking['cancellationReason'] ?? '';

    // Check if caretaker still exists
    return FutureBuilder<bool>(
      future: caretakerId.isNotEmpty
          ? CaretakerDataValidator.caretakerExists(caretakerId)
          : Future.value(false),
      builder: (context, snapshot) {
        final caretakerExists = snapshot.data ?? false;

        // If caretaker doesn't exist, show deleted warning
        if (!caretakerExists && caretakerId.isNotEmpty) {
          return Container(
            margin: EdgeInsets.only(bottom: 16.h),
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Booking Archived',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.sp,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            caretakerName,
                            style: TextStyle(
                              color: Colors.red.withValues(alpha: 0.7),
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Text(
                        'DELETED',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '⚠️ The caretaker associated with this booking has been removed. This booking cannot be modified.',
                    style: TextStyle(
                      color: Colors.red.shade400,
                      fontSize: 12.sp,
                      height: 1.4,
                    ),
                  ),
                ),
                if (createdAt != null) ...[
                  SizedBox(height: 12.h),
                  Text(
                    _formatDate(createdAt),
                    style: TextStyle(
                      color: Colors.red.withValues(alpha: 0.6),
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return Container(
          margin: EdgeInsets.only(bottom: 16.h),
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      caretakerName,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: _getStatusColor(status)),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12.sp,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              // Date
              if (createdAt != null)
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Colors.white60,
                      size: 16.r,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      _formatDate(createdAt),
                      style: TextStyle(color: Colors.white60, fontSize: 12.sp),
                    ),
                  ],
                ),
              SizedBox(height: 12.h),
              // Services
              Text(
                'Services:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.sp,
                ),
              ),
              SizedBox(height: 8.h),
              ...services.map((service) {
                final serviceName = service['serviceName'] ?? '-';
                final price = service['price'] ?? 0;
                return Padding(
                  padding: EdgeInsets.only(left: 8.w, bottom: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '• $serviceName',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.sp,
                        ),
                      ),
                      Text(
                        'PKR ${price.toString()}',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              Divider(color: Colors.white24, height: 16.h),
              // Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Amount:',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                    ),
                  ),
                  Text(
                    'PKR ${totalAmount.toString()}',
                    style: TextStyle(
                      color: PBMCTheme.secondaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15.sp,
                    ),
                  ),
                ],
              ),
              // Cancellation Reason
              if (status == 'cancelled' && cancellationReason.isNotEmpty) ...[
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cancellation Reason:',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.sp,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        cancellationReason,
                        style: TextStyle(
                          color: Colors.red.withValues(alpha: 0.8),
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Action Buttons
              if (status == 'pending' || status == 'accepted') ...[
                SizedBox(height: 12.h),
                Row(
                  children: [
                    // Chat Button (always available)
                    Expanded(
                      flex: status == 'accepted' ? 1 : 1,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            248,
                            245,
                            249,
                          ),
                          padding: EdgeInsets.symmetric(vertical: 10.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                        onPressed: () => _openChat(booking),
                        icon: Icon(Icons.message, size: 18.sp),
                        label: Text('Chat', style: TextStyle(fontSize: 12.sp)),
                      ),
                    ),
                    // Call Button (only when accepted)
                    if (status == 'accepted') ...[
                      SizedBox(width: 8.w),
                      Expanded(
                        flex: 1,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.withValues(
                              alpha: 0.7,
                            ),
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                          ),
                          onPressed: () => _makePhoneCall(booking),
                          icon: Icon(Icons.phone, size: 18.sp),
                          label: Text(
                            'Call',
                            style: TextStyle(fontSize: 12.sp),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 8.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.withValues(alpha: 0.7),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    onPressed: () => _showCancellationDialog(bookingId),
                    child: Text(
                      'Cancel Booking',
                      style: TextStyle(color: Colors.white, fontSize: 13.sp),
                    ),
                  ),
                ),
                if (status == 'accepted' || status == 'completed') ...[
                  SizedBox(height: 12.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.secondaryColor,
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      onPressed: () => _openFeedback(booking, bookingId),
                      icon: Icon(Icons.rate_review, size: 18.sp),
                      label: Text(
                        'Leave Feedback',
                        style: TextStyle(color: Colors.white, fontSize: 13.sp),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  void _showCancellationDialog(String bookingId) {
    String? selectedReason;
    TextEditingController otherReasonController = TextEditingController();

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
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please select a reason:',
                style: TextStyle(color: Colors.white70, fontSize: 13.sp),
              ),
              SizedBox(height: 12.h),
              ...cancellationReasons.map((reason) {
                return RadioListTile<String>(
                  value: reason,
                  groupValue: selectedReason,
                  onChanged: (value) {
                    setState(() {
                      selectedReason = value;
                      if (value != 'Other') {
                        otherReasonController.clear();
                      }
                    });
                  },
                  title: Text(
                    reason,
                    style: TextStyle(color: Colors.white70, fontSize: 12.sp),
                  ),
                  activeColor: PBMCTheme.secondaryColor,
                  controlAffinity: ListTileControlAffinity.leading,
                );
              }).toList(),
              if (selectedReason == 'Other') ...[
                SizedBox(height: 12.h),
                TextField(
                  controller: otherReasonController,
                  style: TextStyle(color: Colors.white),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Please specify...',
                    hintStyle: TextStyle(color: Colors.white30),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Keep Booking',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: selectedReason != null
                  ? () async {
                      final reason = selectedReason == 'Other'
                          ? otherReasonController.text.isNotEmpty
                                ? otherReasonController.text
                                : 'Other'
                          : selectedReason!;
                      Navigator.pop(context);
                      await _cancelBooking(bookingId, reason);
                    }
                  : null,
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
      await FirebaseFirestore.instance
          .collection('caretaker_bookings')
          .doc(bookingId)
          .update({
            'status': 'cancelled',
            'cancellationReason': reason,
            'cancelledAt': FieldValue.serverTimestamp(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking cancelled successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to cancel booking'),
          backgroundColor: Colors.red,
        ),
      );
      print('Error: $e');
    }
  }

  Stream<QuerySnapshot> _getBookingsStream(String motherUid) {
    if (motherUid.isEmpty) {
      return const Stream.empty() as Stream<QuerySnapshot>;
    }

    // Query all bookings for this mother, let client-side handle filtering
    return FirebaseFirestore.instance
        .collection('caretaker_bookings')
        .where('motherUid', isEqualTo: motherUid)
        .snapshots();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _openChat(Map<String, dynamic> booking) {
    final caretakerUid = booking['caretakerUid'] ?? '';
    final caretakerName = booking['caretakerName'] ?? 'Caretaker';

    if (caretakerUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caretaker information not available')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MotherCaretakerChatScreen(
          caretakerUid: caretakerUid,
          caretakerName: caretakerName,
        ),
      ),
    );
  }

  Future<void> _makePhoneCall(Map<String, dynamic> booking) async {
    final caretakerPhone = booking['caretakerPhone'] ?? '';

    if (caretakerPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caretaker phone number not available')),
      );
      return;
    }

    final Uri phoneUri = Uri(scheme: 'tel', path: caretakerPhone);

    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch phone call')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openFeedback(Map<String, dynamic> booking, String bookingId) {
    final caretakerUid = booking['caretakerUid'] ?? '';
    final caretakerName = booking['caretakerName'] ?? 'Caretaker';

    if (caretakerUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caretaker information not available')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CaretakerFeedbackScreen(
          caretakerUid: caretakerUid,
          caretakerName: caretakerName,
          bookingId: bookingId,
        ),
      ),
    );
  }
}
