import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class CaretakerServiceDetailScreen extends StatefulWidget {
  final String serviceId;
  final Map<String, dynamic> serviceData;

  const CaretakerServiceDetailScreen({
    Key? key,
    required this.serviceId,
    required this.serviceData,
  }) : super(key: key);

  @override
  State<CaretakerServiceDetailScreen> createState() =>
      _CaretakerServiceDetailScreenState();
}

class _CaretakerServiceDetailScreenState
    extends State<CaretakerServiceDetailScreen> {
  final Color primaryColor = PBMCTheme.caretakerPrimary;
  final Color accentColor = PBMCTheme.caretakerAccent;
  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color cardColor = PBMCTheme.caretakerCardLight;

  late TextEditingController _serviceNameController;
  late TextEditingController _pricePerDayController;
  late TextEditingController _pricePerMonthController;
  late TextEditingController _descriptionController;
  bool _isEditing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _serviceNameController = TextEditingController(
      text: widget.serviceData['serviceName'] ?? '',
    );
    _pricePerDayController = TextEditingController(
      text: widget.serviceData['amountPerDay']?.toString() ?? '',
    );
    _pricePerMonthController = TextEditingController(
      text: widget.serviceData['amountPerMonth']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.serviceData['description'] ?? '',
    );
  }

  @override
  void dispose() {
    _serviceNameController.dispose();
    _pricePerDayController.dispose();
    _pricePerMonthController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // Utility function to batch insert/update default services with daily and monthly prices
  Future<void> insertOrUpdateDefaultServices(String caretakerUid) async {
    final services = [
      {
        'serviceName': 'Mopping',
        'amountPerDay': 220,
        'amountPerMonth': 5500,
        'description': 'Floor mopping and cleaning',
      },
      {
        'serviceName': 'Cleaning',
        'amountPerDay': 270,
        'amountPerMonth': 6500,
        'description': 'General house cleaning',
      },
      {
        'serviceName': 'Dusting',
        'amountPerDay': 170,
        'amountPerMonth': 4200,
        'description': 'Dusting of all surfaces',
      },
      {
        'serviceName': 'Washing & Ironing',
        'amountPerDay': 320,
        'amountPerMonth': 7500,
        'description': 'Laundry and ironing clothes',
      },
      {
        'serviceName': 'Cooking',
        'amountPerDay': 370,
        'amountPerMonth': 8500,
        'description': 'Meal preparation and cooking',
      },
      {
        'serviceName': 'Dishwashing',
        'amountPerDay': 200,
        'amountPerMonth': 4800,
        'description': 'Washing dishes and utensils',
      },
      {
        'serviceName': 'Grocery Shopping',
        'amountPerDay': 150,
        'amountPerMonth': 3500,
        'description': 'Shopping for groceries',
      },

      {
        'serviceName': 'Window Cleaning',
        'amountPerDay': 180,
        'amountPerMonth': 4000,
        'description': 'Cleaning windows and glass',
      },
      {
        'serviceName': 'Laundry',
        'amountPerDay': 210,
        'amountPerMonth': 5200,
        'description': 'Washing and drying clothes',
      },
      {
        'serviceName': 'Babysitting',
        'amountPerDay': 400,
        'amountPerMonth': 9000,
        'description': 'Child care and babysitting',
      },
    ];

    final batch = FirebaseFirestore.instance.batch();
    final servicesCollection = FirebaseFirestore.instance.collection(
      'services',
    );

    for (final service in services) {
      final doc = servicesCollection.doc();
      batch.set(doc, {
        ...service,
        'caretakerUid': caretakerUid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> _updateService() async {
    if (_serviceNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service name cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_pricePerDayController.text.trim().isEmpty ||
        _pricePerMonthController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Both daily and monthly prices are required'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('services')
          .doc(widget.serviceId)
          .update({
            'serviceName': _serviceNameController.text.trim(),
            'amountPerDay': _pricePerDayController.text.trim(),
            'amountPerMonth': _pricePerMonthController.text.trim(),
            'description': _descriptionController.text.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      setState(() {
        _isEditing = false;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Service updated successfully!'),
          backgroundColor: accentColor,
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating service: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteService() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: backgroundColor,
        title: const Text(
          'Delete Service',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this service? This action cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('services')
          .doc(widget.serviceId)
          .delete();

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate deletion
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Service deleted successfully!'),
            backgroundColor: accentColor,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting service: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    final date = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final createdAt = widget.serviceData['createdAt'] as Timestamp?;
    final updatedAt = widget.serviceData['updatedAt'] as Timestamp?;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          _isEditing ? 'Edit Service' : 'Service Details',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Iconsax.edit_2),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            ),
          if (!_isEditing)
            IconButton(
              icon: const Icon(Iconsax.trash),
              onPressed: _deleteService,
            ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: PBMCTheme.caretakerAccent,
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Service Icon Card
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(24.w),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [primaryColor, accentColor],
                      ),
                      borderRadius: BorderRadius.circular(20.r),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(20.w),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Iconsax.setting_2,
                            color: Colors.white,
                            size: 48.sp,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        ValueListenableBuilder(
                          valueListenable: _isEditing
                              ? _pricePerDayController
                              : ValueNotifier(_pricePerDayController.text),
                          builder: (context, _, __) {
                            final perDay =
                                _pricePerDayController.text.isNotEmpty
                                ? _pricePerDayController.text
                                : '-';
                            final perMonth =
                                _pricePerMonthController.text.isNotEmpty
                                ? _pricePerMonthController.text
                                : '-';
                            return Column(
                              children: [
                                Text(
                                  _serviceNameController.text,
                                  style: TextStyle(
                                    fontSize: 24.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 8.h),
                                Text(
                                  'Per Day: PKR $perDay',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    color: Colors.white70,
                                  ),
                                ),
                                Text(
                                  'Per Month: PKR $perMonth',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // Service Name Field
                  _buildSectionTitle('Service Name'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    controller: _serviceNameController,
                    hint: 'Enter service name',
                    icon: Iconsax.setting_2,
                    enabled: _isEditing,
                  ),
                  SizedBox(height: 20.h),

                  // Price Fields
                  _buildSectionTitle('Price Per Day (PKR)'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    controller: _pricePerDayController,
                    hint: 'Enter daily price',
                    icon: Iconsax.dollar_circle,
                    keyboardType: TextInputType.number,
                    enabled: _isEditing,
                  ),
                  SizedBox(height: 16.h),
                  _buildSectionTitle('Price Per Month (PKR)'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    controller: _pricePerMonthController,
                    hint: 'Enter monthly price',
                    icon: Iconsax.dollar_circle,
                    keyboardType: TextInputType.number,
                    enabled: _isEditing,
                  ),
                  SizedBox(height: 20.h),

                  // Description Field
                  _buildSectionTitle('Description (Optional)'),
                  SizedBox(height: 8.h),
                  _buildTextField(
                    controller: _descriptionController,
                    hint: 'Enter service description',
                    icon: Iconsax.document_text,
                    maxLines: 4,
                    enabled: _isEditing,
                  ),
                  SizedBox(height: 24.h),

                  // Information Cards
                  if (!_isEditing) ...[
                    _buildInfoCard(
                      icon: Iconsax.calendar,
                      title: 'Created',
                      value: _formatDate(createdAt),
                    ),
                    SizedBox(height: 12.h),
                    if (updatedAt != null)
                      _buildInfoCard(
                        icon: Iconsax.edit_2,
                        title: 'Last Updated',
                        value: _formatDate(updatedAt),
                      ),
                  ],

                  SizedBox(height: 32.h),

                  // Action Buttons
                  if (_isEditing) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = false;
                                // Reset to original values
                                _serviceNameController.text =
                                    widget.serviceData['serviceName'] ?? '';
                                _pricePerDayController.text =
                                    widget.serviceData['amountPerDay']
                                        ?.toString() ??
                                    '';
                                _pricePerMonthController.text =
                                    widget.serviceData['amountPerMonth']
                                        ?.toString() ??
                                    '';
                                _descriptionController.text =
                                    widget.serviceData['description'] ?? '';
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[700],
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _updateService,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              'Save Changes',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 32.h),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.white,
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: TextStyle(color: Colors.black87, fontSize: 15.sp),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: const Color.fromARGB(255, 97, 97, 97),
            fontSize: 15.sp,
          ),
          prefixIcon: Icon(icon, color: primaryColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: cardColor,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16.w,
            vertical: 16.h,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: accentColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(icon, color: accentColor, size: 20.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.white70, fontSize: 12.sp),
                ),
                SizedBox(height: 4.h),
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
