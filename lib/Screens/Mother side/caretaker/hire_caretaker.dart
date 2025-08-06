import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pbmc/Screens/Mother%20side/caretaker/profile.dart';
import '../../../constants/pbmc_theme.dart';
import 'audio_call.dart';
import 'chat_Screen.dart';

class FindCaretakerScreen extends StatefulWidget {
  const FindCaretakerScreen({super.key});

  @override
  State<FindCaretakerScreen> createState() => _FindCaretakerScreenState();
}

class _FindCaretakerScreenState extends State<FindCaretakerScreen> {
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _caretakers = [
    {
      'name': 'Ayesha Khan',
      'price': 2500,
      'rating': 4.8,
      'location': 'Gulberg',
      'verified': true,
      'image': 'assets/caretaker1.jpg',
      'reviews': 128,
      'skills': ['Child Care', 'Elderly Care', 'First Aid'],
      'experience': '5 years',
      'languages': ['Urdu', 'Punjabi', 'English'],
      'online': true,
    },
    {
      'name': 'Ali Ahmed',
      'price': 2200,
      'rating': 4.9,
      'location': 'DHA',
      'verified': true,
      'image': 'assets/caretaker2.jpg',
      'reviews': 156,
      'skills': ['Special Needs', 'Pet Care', 'Housekeeping'],
      'experience': '7 years',
      'languages': ['Urdu', 'English'],
      'online': false,
    },
    {
      'name': 'Fatima Malik',
      'price': 2800,
      'rating': 4.7,
      'location': 'Model Town',
      'verified': false,
      'image': 'assets/caretaker3.jpg',
      'reviews': 89,
      'skills': ['Newborn Care', 'Cooking', 'Bilingual'],
      'experience': '3 years',
      'languages': ['Urdu', 'Punjabi'],
      'online': true,
    },
  ];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.primaryColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: const Text(
        'Find a Caretaker',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 20,
        ),
      ),
      centerTitle: true,
      backgroundColor: PBMCTheme.primaryColor,
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        IconButton(
          icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
          onPressed: _showFilterDialog,
          tooltip: 'Filters',
        ),
      ],
    );
  }


  Widget _buildBody() {
    return Column(
      children: [
        _buildSearchBar(),
        _buildFilterChips(),
        Expanded(
          child: _buildCaretakerList(),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() {}),
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            icon: Icon(Icons.search, color: Colors.white),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
              icon: Icon(Icons.close, color: Colors.white),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            )
                : null,
            hintText: 'Search caretakers...',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final locations = [
      'All',
      ..._caretakers.map((c) => c['location'] as String).toSet().toList()
    ];

    return SizedBox(
      height: 50.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        itemCount: locations.length,
        itemBuilder: (context, index) {
          final location = locations[index];
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: FilterChip(
              label: Text(
                location,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: _selectedFilter == location
                      ? Colors.white
                      : Colors.white.withOpacity(0.8),
                ),
              ),
              selected: _selectedFilter == location,
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = selected ? location : 'All';
                });
              },
              selectedColor: PBMCTheme.secondaryColor.withOpacity(0.5),
              checkmarkColor: Colors.white,
              backgroundColor: PBMCTheme.cardColor,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCaretakerList() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      itemCount: _caretakers.length,
      itemBuilder: (context, index) {
        final caretaker = _caretakers[index];
        if (_searchController.text.isNotEmpty &&
            !caretaker['name']
                .toLowerCase()
                .contains(_searchController.text.toLowerCase())) {
          return const SizedBox.shrink();
        }
        if (_selectedFilter != 'All' &&
            _selectedFilter != caretaker['location']) {
          return const SizedBox.shrink();
        }
        return _buildCaretakerCard(caretaker);
      },
    );
  }

  Widget _buildCaretakerCard(Map<String, dynamic> caretaker) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: 16.h),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r)),
      color: PBMCTheme.cardColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: () => _viewProfile(caretaker),
        child: Padding(
          padding: EdgeInsets.all(16.r),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileAvatar(caretaker),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildNameAndVerification(caretaker),
                        SizedBox(height: 4.h),
                        _buildPriceAndLocation(caretaker),
                        SizedBox(height: 4.h),
                        _buildRatingRow(caretaker),
                        SizedBox(height: 8.h),
                        _buildSkillsList(caretaker),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              _buildActionButtons(caretaker),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(Map<String, dynamic> caretaker) {
    return Stack(
      children: [
        Hero(
          tag: 'caretaker-${caretaker['name']}',
          child: CircleAvatar(
            radius: 30.r,
            backgroundImage: AssetImage(caretaker['image']),
          ),
        ),
        if (caretaker['online'])
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 16.r,
              height: 16.r,
              decoration: BoxDecoration(
                color: PBMCTheme.onlineColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: PBMCTheme.cardColor,
                  width: 2.r,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNameAndVerification(Map<String, dynamic> caretaker) {
    return Row(
      children: [
        Text(
          caretaker['name'],
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        if (caretaker['verified'])
          Padding(
            padding: EdgeInsets.only(left: 8.w),
            child: Icon(
              Icons.verified,
              color: Colors.blue[400],
              size: 18.r,
            ),
          ),
      ],
    );
  }

  Widget _buildPriceAndLocation(Map<String, dynamic> caretaker) {
    return Text(
      'PKR ${caretaker['price']}/hr • ${caretaker['location']}',
      style: TextStyle(
        fontSize: 14.sp,
        color: Colors.white70,
      ),
    );
  }

  Widget _buildRatingRow(Map<String, dynamic> caretaker) {
    return Row(
      children: [
        RatingBar.builder(
          initialRating: caretaker['rating'],
          minRating: 1,
          direction: Axis.horizontal,
          allowHalfRating: true,
          itemCount: 5,
          itemSize: 16.r,
          itemBuilder: (context, _) => const Icon(
            Icons.star,
            color: Colors.amber,
          ),
          onRatingUpdate: (rating) {},
          ignoreGestures: true,
        ),
        SizedBox(width: 4.w),
        Text(
          '${caretaker['rating']} (${caretaker['reviews']} reviews)',
          style: TextStyle(
            fontSize: 12.sp,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildSkillsList(Map<String, dynamic> caretaker) {
    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      children: (caretaker['skills'] as List<String>)
          .map((skill) => Chip(
        label: Text(
          skill,
          style: TextStyle(fontSize: 12.sp),
        ),
        backgroundColor: PBMCTheme.secondaryColor.withOpacity(0.2),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ))
          .toList(),
    );
  }

  Widget _buildActionButtons(Map<String, dynamic> caretaker) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 12.h),
              side: BorderSide(color: PBMCTheme.secondaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            onPressed: () => _startChat(caretaker),
            child: Text(
              'Message',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.white,
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            onPressed: () => _startCall(caretaker),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.call, size: 18.r, color: Colors.white),
                SizedBox(width: 4.w),
                Text(
                  'Call',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _viewProfile(Map<String, dynamic> caretaker) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CaretakerProfile(caretaker: caretaker),
      ),
    );
  }

// Add this new method in the _FindCaretakerScreenState class
  void _bookCaretaker(Map<String, dynamic> caretaker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Book ${caretaker['name']}',
          style: TextStyle(fontSize: 18.sp),
        ),
        content: Text(
          'Are you sure you want to book ${caretaker['name']} at PKR ${caretaker['price']}/hr?',
          style: TextStyle(fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(fontSize: 14.sp),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.secondaryColor,
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Successfully booked ${caretaker['name']}!'),
                  backgroundColor: PBMCTheme.onlineColor,
                ),
              );
            },
            child: Text(
              'Confirm',
              style: TextStyle(fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );
  }


  void _startChat(Map<String, dynamic> caretaker) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(caretaker: caretaker),
      ),
    );
  }

  void _startCall(Map<String, dynamic> caretaker) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AudioCallScreen(caretaker: caretaker),
      ),
    );
  }

  void _showFilterDialog() {
    final filters = {
      'Verified Only': false,
      'Under PKR 2500/hr': false,
      '4.5+ Rating': false,
      'Available Now': false,
      'English Speaking': false,
    };

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: PBMCTheme.cardColor,
              title: Text(
                'Filter Options',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: filters.keys
                      .map((key) => CheckboxListTile(
                    title: Text(
                      key,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                      ),
                    ),
                    value: filters[key],
                    onChanged: (value) {
                      setState(() {
                        filters[key] = value ?? false;
                      });
                    },
                    activeColor: PBMCTheme.secondaryColor,
                    checkColor: Colors.white,
                  ))
                      .toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    for (var key in filters.keys) {
                      filters[key] = false;
                    }
                    setState(() {});
                  },
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.secondaryColor,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    'Apply',
                    style: TextStyle(
                      fontSize: 14.sp,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
