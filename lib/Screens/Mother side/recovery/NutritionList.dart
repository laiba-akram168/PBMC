import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/NutritionChatScreen.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/plan.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../Mother/Mother_Dashboard.dart';
import 'MotherPlans.dart';
import 'RevisionStatus.dart';
import 'completedRecoveryPlanScreen.dart';

class NutritionistListScreen extends StatefulWidget {
  const NutritionistListScreen({super.key});

  @override
  State<NutritionistListScreen> createState() => _NutritionistListScreenState();
}

class _NutritionistListScreenState extends State<NutritionistListScreen> {
  List<Map<String, dynamic>> _nutritionists = [];

  String _doctorId = '';
  String _name = " ";
  bool _isLoading = true;
  bool _hasError = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

 

  @override
  void initState() {
    super.initState();
    _loadNutritionists();
    _fetchDoctorId();
  }

  Future<void> _fetchDoctorId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _doctorId = user.uid;
      });
    }
  }

  Future<void> _loadNutritionists() async {
    try {
      final doctorSnapshot = await FirebaseFirestore.instance
          .collection('Doctors')
          .where('specialty', isEqualTo: 'Nutritionist')
          .get();

      List<Map<String, dynamic>> nutritionists = [];

      for (var doc in doctorSnapshot.docs) {
        final doctorData = doc.data();
        final uid = doctorData['uid'];
        print('🔍 Found doctor: ${doctorData['name']} with UID: $uid');

        final profileSnapshot = await FirebaseFirestore.instance
            .collection('doctor-profiles')
            .doc(uid)
            .get();

        final profileData = profileSnapshot.data();

        if (profileData != null) {
          nutritionists.add({
            'uid': uid,
            'name': doctorData['name'] ?? '',
            'specialty': doctorData['specialty'] ?? '',
            'email': doctorData['email'] ?? '',
            'fee': profileData['fee'] ?? 0,
            'profileUrl': profileData['imageUrl'] ?? '',
          });
        } else {
          print('⚠️ No profile found for UID: $uid');
        }
      }

      setState(() {
        _nutritionists = nutritionists;
        _isLoading = false;
      });
    } catch (e) {
      print("❌ Error loading nutritionists: $e");
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Nutrition Specialists'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: PBMCTheme.cardColor,
        foregroundColor: PBMCTheme.accentColor,
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.search_normal),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: const Icon(Iconsax.filter),
            onPressed: _showFilterOptions,
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: PBMCTheme.buildBackground(child: _buildContent()),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: PBMCTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      elevation: 10,
      child: Column(
        children: [
          // Drawer Header
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: PBMCTheme.primaryColor.withOpacity(0.2),
                    child: const Icon(
                      Iconsax.profile_circle,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'My Account',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Drawer Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildDrawerItem(
                  icon: Iconsax.home,
                  title: 'Home',
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),

                _buildDrawerItem(
                  icon: Iconsax.shop,
                  title: 'Completed Plans',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CompletedRecoveryPlansScreen(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Iconsax.refresh,
                  title: 'Revision History',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MotherRevisionStatusScreen(),
                      ),
                    );
                  },
                ),

                _buildDrawerItem(
                  icon: Iconsax.document,
                  title: 'Purchased Plans',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MotherPlansTabScreen()),
                    );
                  },
                ),

                const Divider(height: 20, thickness: 1),
                _buildDrawerItem(
                  icon: Iconsax.backward_item,
                  title: 'Back',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => Dashboard()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: PBMCTheme.primaryColor),
      title: Text(
        title,
        style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 16),
      ),
      onTap: onTap,
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: PBMCTheme.primaryColor),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.warning_2, size: 48, color: PBMCTheme.errorColor),
            const SizedBox(height: 16),
            Text(
              'Failed to load nutritionists',
              style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your connection and try again',
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadNutritionists,
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_nutritionists.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.people, size: 48, color: PBMCTheme.secondaryColor),
            const SizedBox(height: 16),
            Text(
              'No nutritionists available',
              style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Check back later or contact support',
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNutritionists,
      backgroundColor: PBMCTheme.cardColor,
      color: PBMCTheme.primaryColor,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _nutritionists.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final nutritionist = _nutritionists[index];
          return _buildNutritionistCard(nutritionist, index);
        },
      ),
    );
  }

  Widget _buildNutritionistCard(Map<String, dynamic> nutritionist, int index) {
    return Card(
          elevation: 4,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      NutritionistPlansScreen(doctorData: nutritionist),
                ),
              ).then((_) => _loadNutritionists());
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PBMCTheme.cardColor,
                    PBMCTheme.cardColor.withOpacity(0.7),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: PBMCTheme.primaryColor.withOpacity(0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child:
                                nutritionist['profileUrl'] != null &&
                                    nutritionist['profileUrl'].isNotEmpty
                                ? Image.network(
                                    nutritionist['profileUrl'],
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            _buildPlaceholderAvatar(
                                              nutritionist['name'],
                                            ),
                                  )
                                : _buildPlaceholderAvatar(nutritionist['name']),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nutritionist['name'],
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: PBMCTheme.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),

                              // Specialty with icon
                              Row(
                                children: [
                                  Icon(
                                    Iconsax.verify,
                                    size: 16,
                                    color: PBMCTheme.primaryColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    nutritionist['specialty'],
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: PBMCTheme.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Rating and experience section
                              Row(
                                children: [
                                  Icon(
                                    Iconsax.star,
                                    size: 16,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '4.8', // You can replace with actual rating data
                                    style: TextStyle(
                                      color: PBMCTheme.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Icon(
                                    Iconsax.calendar,
                                    size: 16,
                                    color: PBMCTheme.primaryColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '5+ years',
                                    style: TextStyle(
                                      color: PBMCTheme.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                PBMCTheme.primaryColor,
                                PBMCTheme.primaryColor,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '\PKR ${nutritionist['fee']} / session',
                            style: TextStyle(
                              fontSize: 16,
                              color: PBMCTheme.accentColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        // Action buttons
                        Row(
                          children: [
                            // Message button
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: PBMCTheme.primaryColor,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Iconsax.message,
                                  color: PBMCTheme.accentColor,
                                ),
                                onPressed: () =>
                                    _startChat(context, nutritionist),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Book button
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: PBMCTheme.primaryColor,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Iconsax.calendar_add,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => NutritionistPlansScreen(
                                        doctorData: nutritionist,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(delay: (100 * index).ms)
        .animate()
        .slideX(begin: 0.2, end: 0, curve: Curves.easeOut, duration: 300.ms);
  }

  Widget _buildPlaceholderAvatar(String name) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'N',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: PBMCTheme.primaryColor,
        ),
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Nutritionists'),
        content: TextField(
          decoration: InputDecoration(
            hintText: 'Search by name or specialty...',
            prefixIcon: const Icon(Iconsax.search_normal),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (value) {
            // Implement search functionality
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              // Implement search
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
            ),
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: PBMCTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Filter Options',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _buildFilterOption('Experience', [
              'All',
              '1-3 years',
              '3-5 years',
              '5+ years',
            ]),
            _buildFilterOption('Rating', ['All', '4+', '4.5+', '5']),
            _buildFilterOption('Fee Range', [
              'All',
              '\$0-\$50',
              '\$50-\$100',
              '\$100+',
            ]),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: PBMCTheme.primaryColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Reset',
                      style: TextStyle(color: PBMCTheme.primaryColor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Apply filters
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String title, List<String> options) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: options
                .map(
                  (option) => FilterChip(
                    label: Text(option),
                    selected: false,
                    onSelected: (selected) {},
                    backgroundColor: PBMCTheme.cardColor,
                    selectedColor: PBMCTheme.primaryColor.withOpacity(0.2),
                    labelStyle: TextStyle(color: PBMCTheme.textPrimary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: PBMCTheme.secondaryColor.withOpacity(0.3),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  void _startChat(
    BuildContext context,
    Map<String, dynamic> nutritionist,
  ) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please log in to start a chat")),
      );
      return;
    }

    try {
      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (!motherSnapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Mother profile not found")),
        );
        return;
      }

      final motherData = motherSnapshot.data();
      final motherId = currentUser.uid;
      final doctorId = nutritionist['uid'] ?? '';
      final doctorName = nutritionist['name'] ?? 'Doctor';

      if (doctorId.isEmpty) {
        print("❌ Error: Doctor ID is null or empty");
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NutritionChatScreen(
            nutritionistId: nutritionist['uid'],
            nutritionistName: nutritionist['name'] ?? 'Nutritionist',
            planId: '', // Provide actual planId if available
            planTitle: '', // Provide actual planTitle if available
          ),
        ),
      );
    } catch (e, stack) {
      print('❌ Error in _startChat: $e');
      print('🔍 StackTrace: $stack');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Something went wrong")));
    }
  }
}
