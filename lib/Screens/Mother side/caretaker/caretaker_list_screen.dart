import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/model/caretaker_model.dart';
import '../../../constants/pbmc_theme.dart';
import 'caretaker_detail_screen.dart';

class CaretakerListScreen extends StatefulWidget {
  const CaretakerListScreen({Key? key}) : super(key: key);

  @override
  State<CaretakerListScreen> createState() => _CaretakerListScreenState();
}

class _CaretakerListScreenState extends State<CaretakerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          // Search Bar
          Padding(
            padding: EdgeInsets.all(16.r),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: Colors.white),
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search by name or skill...',
                hintStyle: TextStyle(color: Colors.white60),
                prefixIcon: Icon(Icons.search, color: Colors.white60),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: Colors.white24),
                ),
              ),
            ),
          ),
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              children: [
                _buildFilterChip('All', 'all'),
                SizedBox(width: 8.w),
                _buildFilterChip('Available Now', 'available'),
                SizedBox(width: 8.w),
                _buildFilterChip('Experienced', 'experienced'),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          // Caretakers List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getCaretakersStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading caretakers',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                final filteredDocs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final firstName = (data['firstName'] ?? '')
                      .toString()
                      .toLowerCase();
                  final lastName = (data['lastName'] ?? '')
                      .toString()
                      .toLowerCase();
                  final searchLower = _searchQuery.toLowerCase();

                  bool matchesSearch =
                      firstName.contains(searchLower) ||
                      lastName.contains(searchLower);

                  if (_selectedFilter == 'available') {
                    return matchesSearch;
                  } else if (_selectedFilter == 'experienced') {
                    final experience = (data['experience'] ?? 0) as int;
                    return matchesSearch && experience >= 2;
                  }
                  return matchesSearch;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_off,
                          size: 60.r,
                          color: Colors.white24,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'No caretakers found',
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
                    vertical: 8.h,
                  ),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final caretaker =
                        filteredDocs[index].data() as Map<String, dynamic>;
                    return _buildCaretakerCard(context, caretaker);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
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

  Widget _buildCaretakerCard(
    BuildContext context,
    Map<String, dynamic> caretaker,
  ) {
    final profileUrl = caretaker['profile_url'] ?? '';
    final firstName = caretaker['firstName'] ?? '-';
    final lastName = caretaker['lastName'] ?? '-';
    final experience = caretaker['experience'] ?? 0;
    final location = caretaker['location'] ?? '-';
    final rating = caretaker['rating'] ?? 4.5;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Image
          Container(
            width: 70.r,
            height: 70.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.secondaryColor.withOpacity(0.3),
                  PBMCTheme.primaryColor.withOpacity(0.5),
                ],
              ),
            ),
            child: CircleAvatar(
              radius: 35.r,
              backgroundColor: Colors.white,
              backgroundImage: (profileUrl.isNotEmpty)
                  ? NetworkImage(profileUrl)
                  : null,
              child: (profileUrl.isEmpty)
                  ? Icon(Icons.person, size: 35.r, color: Colors.grey)
                  : null,
            ),
          ),
          SizedBox(width: 12.w),
          // Info and Actions
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '$firstName $lastName',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15.sp,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.info_outline, color: Colors.white54, size: 20.r),
                      tooltip: 'View Profile',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CaretakerDetailScreen(
                              caretaker: CaretakerModel.fromMap(
                                caretaker,
                                caretaker['id'] ?? '',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: Colors.white60,
                      size: 14.r,
                    ),
                    SizedBox(width: 4.w),
                    Expanded(
                      child: Text(
                        location,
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
                SizedBox(height: 6.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 14.r),
                        SizedBox(width: 4.w),
                        Text(
                          '$rating',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.work, color: Colors.white60, size: 14.r),
                        SizedBox(width: 4.w),
                        Text(
                          '$experience years',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.secondaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
                    ),
                    icon: Icon(Icons.send, size: 18.r, color: Colors.white),
                    label: Text('Request Service', style: TextStyle(fontSize: 13.sp, color: Colors.white)),
                    onPressed: () => _showRequestDialog(context, caretaker),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Show a dialog for service selection and request confirmation
  void _showRequestDialog(BuildContext context, Map<String, dynamic> caretaker) {
    final List<String> services = List<String>.from(caretaker['services'] ?? []);
    String? selectedService;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Request Service', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Select a service to request:'),
                  SizedBox(height: 12),
                  DropdownButton<String>(
                    value: selectedService,
                    hint: Text('Choose service'),
                    isExpanded: true,
                    items: services.map((service) {
                      return DropdownMenuItem<String>(
                        value: service,
                        child: Text(service),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => selectedService = value);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: selectedService == null
                      ? null
                      : () async {
                          await _sendRequest(context, caretaker, selectedService!);
                        },
                  child: Text('Send Request'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Send request to Firestore (or your backend)
  Future<void> _sendRequest(BuildContext context, Map<String, dynamic> caretaker, String service) async {
    try {
      final userId = 'mother_id'; // TODO: Replace with actual mother user ID from auth
      final caretakerId = caretaker['id'] ?? '';
      await FirebaseFirestore.instance.collection('requests').add({
        'motherId': userId,
        'caretakerId': caretakerId,
        'service': service,
        'status': 'pending',
        'timestamp': FieldValue.serverTimestamp(),
      });
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request sent successfully!')),
      );
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send request. Please try again.')),
      );
    }
  }

  Stream<QuerySnapshot> _getCaretakersStream() {
    return FirebaseFirestore.instance
        .collection('caretaker_registration')
        .where('userType', isEqualTo: 'caretaker')
        .snapshots();
  }
}
