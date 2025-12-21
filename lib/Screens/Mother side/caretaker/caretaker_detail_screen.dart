import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../constants/pbmc_theme.dart';

class CaretakerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> caretaker;
  const CaretakerDetailScreen({Key? key, required this.caretaker})
    : super(key: key);

  @override
  State<CaretakerDetailScreen> createState() => _CaretakerDetailScreenState();
}

class _CaretakerDetailScreenState extends State<CaretakerDetailScreen> {
  List<Map<String, dynamic>> services = [];
  List<int> selectedServiceIndices = [];
  double totalAmount = 0.0;
  bool isLoadingServices = false;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  void _loadServices() async {
    setState(() => isLoadingServices = true);
    try {
      // Try to load services from caretaker_services collection
      final snapshot = await FirebaseFirestore.instance
          .collection('caretaker_services')
          .where('caretakerId', isEqualTo: widget.caretaker['uid'] ?? '')
          .get();

      if (snapshot.docs.isNotEmpty) {
        final loadedServices = snapshot.docs.map((doc) {
          return {
            'id': doc.id,
            'serviceName': doc['serviceName'] ?? '-',
            'price': (doc['price'] ?? 0).toDouble(),
            'description': doc['description'] ?? '',
          };
        }).toList();

        setState(() {
          services = loadedServices;
          isLoadingServices = false;
        });
      } else {
        // If no services found, use default services
        _setDefaultServices();
      }
    } catch (e) {
      // If collection doesn't exist or error occurs, use default services
      print('Error loading services: $e');
      _setDefaultServices();
    }
  }

  void _setDefaultServices() {
    setState(() {
      services = [
        {
          'id': '1',
          'serviceName': 'Daily Care',
          'price': 5000.0,
          'description': 'Full day care service (8-10 hours)',
        },
        {
          'id': '2',
          'serviceName': 'Part-time Care',
          'price': 3000.0,
          'description': 'Half day care service (4-5 hours)',
        },
        {
          'id': '3',
          'serviceName': 'Night Care',
          'price': 4000.0,
          'description': 'Night time care service',
        },
        {
          'id': '4',
          'serviceName': 'Feeding & Nursing',
          'price': 2000.0,
          'description': 'Feeding and basic nursing assistance',
        },
        {
          'id': '5',
          'serviceName': 'Activity Engagement',
          'price': 1500.0,
          'description': 'Play and learning activities',
        },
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
        total += services[index]['price'] as double;
      }
    }
    setState(() => totalAmount = total);
  }

  Future<bool> _checkExistingBooking() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final motherUid = currentUser?.uid ?? '';
      final caretakerUid = widget.caretaker['uid'] ?? '';

      final existingBooking = await FirebaseFirestore.instance
          .collection('caretaker_bookings')
          .where('motherUid', isEqualTo: motherUid)
          .where('caretakerUid', isEqualTo: caretakerUid)
          .where('status', whereIn: ['pending', 'accepted'])
          .get();

      return existingBooking.docs.isNotEmpty;
    } catch (e) {
      print('Error checking booking: $e');
      return false;
    }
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

    // Check for existing booking
    final hasExisting = await _checkExistingBooking();
    if (hasExisting) {
      _showSnackBar(
        'You already have an active booking with this caretaker. Please cancel it first.',
        Colors.orange,
      );
      return;
    }

    _showConfirmationDialog();
  }

  void _showConfirmationDialog() {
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
                'Caretaker: ${widget.caretaker['firstName']} ${widget.caretaker['lastName']}',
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
                          service['serviceName'],
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                      Text(
                        'PKR ${service['price'].toStringAsFixed(0)}',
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
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
            ),
            onPressed: () {
              Navigator.pop(context);
              _sendBookingRequest();
            },
            child: Text('Send Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBookingRequest() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final motherUid = currentUser?.uid ?? '';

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
        return {
          'serviceName': service['serviceName'],
          'price': service['price'],
        };
      }).toList();

      // Create booking
      await FirebaseFirestore.instance.collection('caretaker_bookings').add({
        'caretakerUid': widget.caretaker['uid'] ?? '',
        'caretakerName':
            '${widget.caretaker['firstName'] ?? ''} ${widget.caretaker['lastName'] ?? ''}'
                .trim(),
        'caretakerEmail': widget.caretaker['email'] ?? '',
        'caretakerPhone': widget.caretaker['phone'] ?? '',
        'motherUid': motherUid,
        'motherName': motherName,
        'services': selectedServices,
        'totalAmount': totalAmount,
        'status': 'pending',
        'cancellationReason': '',
        'createdAt': FieldValue.serverTimestamp(),
        'acceptedAt': null,
        'cancelledAt': null,
      });

      if (mounted) {
        Navigator.pop(context);
        _showSnackBar(
          'Booking request sent successfully!',
          PBMCTheme.secondaryColor,
        );
      }
    } catch (e) {
      _showSnackBar('Failed to send booking request', Colors.red);
      print('Error: $e');
    }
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
    final profileUrl = widget.caretaker['profile_url'] ?? '';
    final firstName = widget.caretaker['firstName'] ?? '-';
    final lastName = widget.caretaker['lastName'] ?? '-';
    final email = widget.caretaker['email'] ?? '-';
    final phone = widget.caretaker['phone'] ?? '-';
    final location = widget.caretaker['location'] ?? '-';
    final experience = widget.caretaker['experience'] ?? 0;
    final availableFrom = widget.caretaker['availability']?['from'] ?? '-';
    final availableTo = widget.caretaker['availability']?['to'] ?? '-';
    final rating = widget.caretaker['rating'] ?? 4.5;
    final description =
        widget.caretaker['description'] ?? 'Professional caretaker';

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
                _buildProfileSection(profileUrl, firstName, lastName, rating),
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
    String firstName,
    String lastName,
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
          '$firstName $lastName',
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
              '$rating/5.0',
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
                                service['serviceName'],
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.sp,
                                ),
                              ),
                              if (service['description'].isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 4.h),
                                  child: Text(
                                    service['description'],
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
                        Text(
                          'PKR ${service['price'].toStringAsFixed(0)}',
                          style: TextStyle(
                            color: PBMCTheme.secondaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                          ),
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
}
