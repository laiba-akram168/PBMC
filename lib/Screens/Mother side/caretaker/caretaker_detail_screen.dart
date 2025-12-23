import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../model/caretaker_model.dart';
import '../../../model/caretaker_service_model.dart';
import '../../../model/booking_request_model.dart';
import '../../../services/caretaker_booking_repository.dart';
import '../../../widgets/booking_skeleton_loader.dart';

class CaretakerDetailScreen extends StatefulWidget {
  final CaretakerModel caretaker;
  const CaretakerDetailScreen({Key? key, required this.caretaker})
    : super(key: key);

  @override
  State<CaretakerDetailScreen> createState() => _CaretakerDetailScreenState();
}

class _CaretakerDetailScreenState extends State<CaretakerDetailScreen> {
  final CaretakerBookingRepository _repository = CaretakerBookingRepository();

  List<CaretakerServiceModel> services = [];
  List<int> selectedServiceIndices = [];
  double totalAmount = 0.0;
  bool isLoadingServices = false;
  bool isSubmitting = false;

  // Duration fields
  DateTime? startDate;
  DateTime? endDate;
  int? durationDays;
  int? durationHours;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  void _loadServices() async {
    setState(() => isLoadingServices = true);
    try {
      final loadedServices = await _repository.getCaretakerServices(
        widget.caretaker.uid,
      );

      // Always add default services as well
      final defaultServices = [
        CaretakerServiceModel(
          id: '1',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Daily Care',
          amountPerDay: 500.0,
          amountPerMonth: 12500.0,
          description: 'Full day care service (8-10 hours)',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '2',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Part-time Care',
          amountPerDay: 300.0,
          amountPerMonth: 7500.0,
          description: 'Half day care service (4-5 hours)',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '3',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Night Care',
          amountPerDay: 400.0,
          amountPerMonth: 10000.0,
          description: 'Night time care service',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '4',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Feeding & Nursing',
          amountPerDay: 200.0,
          amountPerMonth: 5000.0,
          description: 'Feeding and basic nursing assistance',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '5',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Activity Engagement',
          amountPerDay: 150.0,
          amountPerMonth: 3750.0,
          description: 'Play and learning activities',
          createdAt: DateTime.now(),
        ),
      ];

      setState(() {
        services = [...loadedServices, ...defaultServices];
        isLoadingServices = false;
      });
    } catch (e) {
      print('Error loading services: $e');
      _setDefaultServices();
    }
  }

  void _setDefaultServices() {
    setState(() {
      services = [
        CaretakerServiceModel(
          id: '1',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Daily Care',
          amountPerDay: 500.0,
          amountPerMonth: 12500.0,
          description: 'Full day care service (8-10 hours)',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '2',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Part-time Care',
          amountPerDay: 300.0,
          amountPerMonth: 7500.0,
          description: 'Half day care service (4-5 hours)',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '3',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Night Care',
          amountPerDay: 400.0,
          amountPerMonth: 10000.0,
          description: 'Night time care service',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '4',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Feeding & Nursing',
          amountPerDay: 200.0,
          amountPerMonth: 5000.0,
          description: 'Feeding and basic nursing assistance',
          createdAt: DateTime.now(),
        ),
        CaretakerServiceModel(
          id: '5',
          caretakerId: widget.caretaker.uid,
          serviceName: 'Activity Engagement',
          amountPerDay: 150.0,
          amountPerMonth: 3750.0,
          description: 'Play and learning activities',
          createdAt: DateTime.now(),
        ),
      ];
      isLoadingServices = false;
    });
  }

  void _toggleService(int index) {
    setState(() {
      if (selectedServiceIndices.contains(index)) {
        selectedServiceIndices.remove(index);
      } else {
        selectedServiceIndices.add(index);
      }
      _calculateTotal();
    });
  }

  void _calculateTotal() {
    double total = 0.0;
    for (int index in selectedServiceIndices) {
      if (index < services.length) {
        // Use amountPerDay as the default price
        total += services[index].amountPerDay;
      }
    }
    // Multiply by durationDays if set and > 0
    int days = durationDays ?? 1;
    total *= days;
    setState(() => totalAmount = total);
  }

  Future<void> _submitBooking() async {
    if (selectedServiceIndices.isEmpty) {
      _showSnackBar('Please select at least one service', Colors.orange);
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showSnackBar('Please log in to book a caretaker', Colors.red);
      return;
    }

    _showConfirmationDialog();
  }

  void _showConfirmationDialog() {
    _calculateTotal();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PBMCTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          'Confirm Booking',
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
                'Caretaker: ${widget.caretaker.fullName}',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                'Selected Services:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                ),
              ),
              SizedBox(height: 8.h),
              ...selectedServiceIndices.map((index) {
                final service = services[index];
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          service.serviceName,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                      Text(
                        'PKR ${service.amountPerDay.toStringAsFixed(0)}/day',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              Divider(color: Colors.white24, height: 16.h),

              // Duration Info
              if (startDate != null || durationDays != null) ...[
                Text(
                  'Duration:',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  '${durationDays ?? 1} days${durationHours != null ? ', $durationHours hours/day' : ''}',
                  style: TextStyle(color: Colors.white70, fontSize: 13.sp),
                ),
                Divider(color: Colors.white24, height: 16.h),
              ],

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Amount:',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15.sp,
                    ),
                  ),
                  Text(
                    'PKR ${totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: PBMCTheme.secondaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16.sp,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting ? null : () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
            ),
            onPressed: isSubmitting
                ? null
                : () {
                    Navigator.pop(context);
                    _sendBookingRequest();
                  },
            child: isSubmitting
                ? SizedBox(
                    width: 16.w,
                    height: 16.h,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text('Send Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBookingRequest() async {
    setState(() => isSubmitting = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        _showSnackBar('Please log in to book a caretaker', Colors.red);
        return;
      }

      final motherUid = currentUser.uid;

      // Get mother name
      String motherName = '';
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherUid)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null) {
          motherName =
              ((data['firstName'] ?? '') + ' ' + (data['lastName'] ?? ''))
                  .trim();
          if (motherName.isEmpty && data['displayName'] != null) {
            motherName = data['displayName'];
          }
        }
      }

      // Build services list
      final selectedServices = selectedServiceIndices.map((index) {
        final service = services[index];
        return ServiceSelection(
          serviceName: service.serviceName,
          price: service.amountPerDay,
        );
      }).toList();

      // Create booking using repository (SINGLE collection, no dual writes!)
      final bookingId = await _repository.createBookingRequest(
        motherUid: motherUid,
        motherName: motherName,
        caretaker: widget.caretaker,
        services: selectedServices,
        totalAmount: totalAmount,
        startDate: startDate,
        endDate: endDate,
        durationDays: durationDays,
        durationHours: durationHours,
      );

      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog();
      }
    } catch (e) {
      if (e.toString().contains('already have an active booking')) {
        _showSnackBar(
          'You already have an active booking with this caretaker',
          Colors.orange,
        );
      } else {
        _showSnackBar(
          'Failed to send booking request: ${e.toString()}',
          Colors.red,
        );
      }
      print('Error: $e');
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: PBMCTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 64.r),
            SizedBox(height: 16.h),
            Text(
              'Booking Request Sent!',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12.h),
            Text(
              'Your booking request has been sent to ${widget.caretaker.fullName}. You will be notified when they respond.',
              style: TextStyle(color: Colors.white70, fontSize: 14.sp),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
            ),
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close detail screen
            },
            child: Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: bgColor,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileUrl = widget.caretaker.profileUrl ?? '';
    final email = widget.caretaker.email;
    final phone = widget.caretaker.phone;
    final location = widget.caretaker.location ?? '-';
    final experience = widget.caretaker.experience;
    final availableFrom = widget.caretaker.availability?['from'] ?? '-';
    final availableTo = widget.caretaker.availability?['to'] ?? '-';
    final rating = widget.caretaker.rating;
    final description =
        widget.caretaker.description ?? 'Professional caretaker';

    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Caretaker Details', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [PBMCTheme.cardColor, PBMCTheme.primaryColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Profile Section
                _buildProfileSection(
                  profileUrl,
                  widget.caretaker.fullName,
                  rating,
                ),
                SizedBox(height: 24.h),
                // Info Cards
                _buildInfoCard('Contact Information', [
                  _infoRow(Icons.email, email),
                  SizedBox(height: 12.h),
                  _infoRow(Icons.phone, phone),
                  SizedBox(height: 12.h),
                  _infoRow(Icons.location_on, location),
                ]),
                SizedBox(height: 16.h),
                _buildInfoCard('Professional Details', [
                  Row(
                    children: [
                      Icon(Icons.work, color: Colors.white70, size: 20),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          '$experience years experience',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Icon(Icons.access_time, color: Colors.white70, size: 20),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          'Available: $availableFrom - $availableTo',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 20),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          'Rating: $rating/5.0',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ]),
                SizedBox(height: 16.h),
                // Description
                _buildInfoCard('About', [
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14.sp,
                      height: 1.5,
                    ),
                  ),
                ]),
                SizedBox(height: 24.h),
                // Services Section
                _buildServicesSection(),
                SizedBox(height: 24.h),

                // Duration Selection Section
                _buildDurationSection(),
                SizedBox(height: 24.h),

                // Total Amount Display
                if (totalAmount > 0)
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: PBMCTheme.secondaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: PBMCTheme.secondaryColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Amount:',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16.sp,
                          ),
                        ),
                        Text(
                          'PKR ${totalAmount.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: PBMCTheme.secondaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: 20.h),
                // Book Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.secondaryColor,
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 6,
                    ),
                    onPressed: _submitBooking,
                    child: Text(
                      'Send Booking Request',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 30.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSection(
    String profileUrl,
    String fullName,
    double rating,
  ) {
    return Column(
      children: [
        Container(
          width: 120.r,
          height: 120.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                PBMCTheme.secondaryColor.withValues(alpha: 0.3),
                PBMCTheme.primaryColor.withValues(alpha: 0.5),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 60.r,
            backgroundColor: Colors.white,
            backgroundImage: (profileUrl.isNotEmpty)
                ? NetworkImage(profileUrl)
                : null,
            child: (profileUrl.isEmpty)
                ? Icon(Icons.person, size: 60.r, color: Colors.grey)
                : null,
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          fullName,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24.sp,
          ),
        ),
        SizedBox(height: 8.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.star, color: Colors.amber, size: 20.r),
            SizedBox(width: 4.w),
            Text(
              '${rating.toStringAsFixed(1)}/5.0',
              style: TextStyle(color: Colors.white70, fontSize: 14.sp),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 12.h),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.white70, fontSize: 14.sp),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildServicesSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Services & Charges',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 12.h),
          if (isLoadingServices)
            Center(child: CircularProgressIndicator())
          else if (services.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Center(
                child: Text(
                  'No services available',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            Column(
              children: List.generate(services.length, (index) {
                final service = services[index];
                final isSelected = selectedServiceIndices.contains(index);
                return Container(
                  margin: EdgeInsets.only(bottom: 10.h),
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? PBMCTheme.secondaryColor.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSelected
                          ? PBMCTheme.secondaryColor
                          : Colors.white24,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: GestureDetector(
                    onTap: () => _toggleService(index),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isSelected,
                          onChanged: (_) => _toggleService(index),
                          activeColor: PBMCTheme.secondaryColor,
                          checkColor: Colors.white,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.serviceName,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.sp,
                                ),
                              ),
                              if (service.description.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 4.h),
                                  child: Text(
                                    service.description,
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12.sp,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'PKR ${service.amountPerDay.toStringAsFixed(0)}/day',
                              style: TextStyle(
                                color: PBMCTheme.secondaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.sp,
                              ),
                            ),
                            Text(
                              'PKR ${service.amountPerMonth.toStringAsFixed(0)}/month',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 11.sp,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildDurationSection() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Service Duration',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 16.h),

          // Date Selection Row
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: startDate ?? DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (context, child) {
                        return Theme(
                          data: ThemeData.dark().copyWith(
                            colorScheme: ColorScheme.dark(
                              primary: PBMCTheme.secondaryColor,
                              surface: PBMCTheme.primaryColor,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() {
                        startDate = picked;
                        if (endDate != null && endDate!.isBefore(picked)) {
                          endDate = null;
                        }
                        _calculateDuration();
                      });
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: startDate != null
                          ? PBMCTheme.secondaryColor.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: startDate != null
                            ? PBMCTheme.secondaryColor
                            : Colors.white24,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Date',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12.sp,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: PBMCTheme.secondaryColor,
                              size: 16.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              startDate != null
                                  ? '${startDate!.day}/${startDate!.month}/${startDate!.year}'
                                  : 'Select Date',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    if (startDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select start date first'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          endDate ?? startDate!.add(const Duration(days: 1)),
                      firstDate: startDate!,
                      lastDate: startDate!.add(const Duration(days: 365)),
                      builder: (context, child) {
                        return Theme(
                          data: ThemeData.dark().copyWith(
                            colorScheme: ColorScheme.dark(
                              primary: PBMCTheme.secondaryColor,
                              surface: PBMCTheme.primaryColor,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() {
                        endDate = picked;
                        _calculateDuration();
                      });
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: endDate != null
                          ? PBMCTheme.secondaryColor.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: endDate != null
                            ? PBMCTheme.secondaryColor
                            : Colors.white24,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'End Date',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12.sp,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: PBMCTheme.secondaryColor,
                              size: 16.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              endDate != null
                                  ? '${endDate!.day}/${endDate!.month}/${endDate!.year}'
                                  : 'Select Date',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),

          // Duration Input Row
          Row(
            children: [
              Expanded(
                child: TextField(
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Days',
                    labelStyle: TextStyle(color: Colors.white60),
                    hintText: 'e.g., 7',
                    hintStyle: TextStyle(color: Colors.white30),
                    prefixIcon: Icon(
                      Icons.event,
                      color: PBMCTheme.secondaryColor,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: PBMCTheme.secondaryColor,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      durationDays = int.tryParse(value);
                    });
                  },
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: TextField(
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Hours/Day',
                    labelStyle: TextStyle(color: Colors.white60),
                    hintText: 'e.g., 8',
                    hintStyle: TextStyle(color: Colors.white30),
                    prefixIcon: Icon(
                      Icons.access_time,
                      color: PBMCTheme.secondaryColor,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: PBMCTheme.secondaryColor,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      durationHours = int.tryParse(value);
                    });
                  },
                ),
              ),
            ],
          ),

          // Duration Summary
          if (startDate != null && endDate != null)
            Padding(
              padding: EdgeInsets.only(top: 12.h),
              child: Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: PBMCTheme.secondaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: PBMCTheme.secondaryColor,
                      size: 16.sp,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'Total: ${endDate!.difference(startDate!).inDays + 1} days',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _calculateDuration() {
    if (startDate != null && endDate != null) {
      setState(() {
        durationDays = endDate!.difference(startDate!).inDays + 1;
      });
    }
  }
}
