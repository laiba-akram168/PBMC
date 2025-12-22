import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../model/caretaker_model.dart';
import '../../../services/caretaker_booking_repository.dart';
import '../../../widgets/booking_skeleton_loader.dart';
import 'audio_call.dart';
import 'chat_Screen.dart';
import 'caretaker_detail_screen.dart';

class FindCaretakerScreen extends StatefulWidget {
  const FindCaretakerScreen({super.key});

  @override
  State<FindCaretakerScreen> createState() => _FindCaretakerScreenState();
}

class _FindCaretakerScreenState extends State<FindCaretakerScreen> {
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  final CaretakerBookingRepository _repository = CaretakerBookingRepository();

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
      backgroundColor: PBMCTheme.motherLight,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Find a Caretaker',
        style: TextStyle(
          color: PBMCTheme.motherTextPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 20,
        ),
      ),
      centerTitle: true,
      backgroundColor: PBMCTheme.motherCardLight,
      elevation: 0,
      iconTheme: IconThemeData(color: PBMCTheme.motherSecondary),
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherCardGradient),
      ),
      actions: [
        /*  IconButton(
          icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
          onPressed: _showFilterDialog,
          tooltip: 'Filters',
        ),*/
      ],
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _buildSearchBar(),
        _buildFilterChips(),
        Expanded(child: _buildCaretakerList()),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() {}),
          style: TextStyle(
            color: PBMCTheme.motherTextPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            prefixIcon: Container(
              margin: EdgeInsets.only(left: 12, right: 4),
              child: Icon(
                Icons.search,
                color: PBMCTheme.motherSecondary,
                size: 26,
              ),
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, color: PBMCTheme.motherPrimary),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            hintText: 'Search caretakers...',
            hintStyle: TextStyle(
              color: PBMCTheme.motherTextPrimary.withOpacity(0.5),
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 18),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    // No location filter since location is not present in Firestore
    return const SizedBox.shrink();
  }

  Widget _buildCaretakerList() {
    return StreamBuilder<List<CaretakerModel>>(
      stream: _repository.streamCaretakers(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            itemCount: 3,
            itemBuilder: (context, index) => BookingSkeletonLoader(isMotherView: true),
          );
        }

        // Error state
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading caretakers',
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        // Get caretakers from snapshot
        final allCaretakers = snapshot.data ?? [];

        // Filter caretakers by search text
        final searchText = _searchController.text.trim().toLowerCase();
        final filteredCaretakers = searchText.isEmpty
            ? allCaretakers
            : allCaretakers.where((caretaker) {
                final name = caretaker.fullName.toLowerCase();
                return name.contains(searchText);
              }).toList();

        // Empty state
        if (filteredCaretakers.isEmpty) {
          return Center(
            child: Text(
              searchText.isEmpty
                  ? 'No caretakers available'
                  : 'No caretakers match your search',
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        // Caretaker list
        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          itemCount: filteredCaretakers.length,
          itemBuilder: (context, index) {
            final caretaker = filteredCaretakers[index];
            final availableFrom = caretaker.availability?['from'] ?? '-';
            final availableTo = caretaker.availability?['to'] ?? '-';

            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CaretakerDetailScreen(caretaker: caretaker),
                  ),
                );
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 10.h),
                padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 14.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      PBMCTheme.cardColor.withValues(alpha: 0.85),
                      PBMCTheme.primaryColor.withValues(alpha: 0.95),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.white12, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            PBMCTheme.secondaryColor.withValues(alpha: 0.3),
                            PBMCTheme.primaryColor.withValues(alpha: 0.5),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 30.r,
                        backgroundColor: Colors.white,
                        backgroundImage: (caretaker.profileUrl != null && caretaker.profileUrl!.isNotEmpty)
                            ? NetworkImage(caretaker.profileUrl!)
                            : null,
                        child: (caretaker.profileUrl == null || caretaker.profileUrl!.isEmpty)
                            ? Icon(Icons.person, size: 30.r, color: Colors.grey)
                            : null,
                      ),
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            caretaker.fullName,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.1,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                color: Colors.white70,
                                size: 16,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Available: $availableFrom - $availableTo',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          if (caretaker.rating > 0) ...[
                            SizedBox(height: 2.h),
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  '${caretaker.rating.toStringAsFixed(1)} Rating',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
                      .map(
                        (key) => CheckboxListTile(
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
                        ),
                      )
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
                    style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.secondaryColor,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text('Apply', style: TextStyle(fontSize: 14.sp)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
