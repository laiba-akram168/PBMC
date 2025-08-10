import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/NutritionList.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/planRevision.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/animation.dart';
import 'package:shimmer/shimmer.dart';

class PurchasedPlansScreen extends StatefulWidget {
  const PurchasedPlansScreen({super.key});

  @override
  State<PurchasedPlansScreen> createState() => _PurchasedPlansScreenState();
}

class _PurchasedPlansScreenState extends State<PurchasedPlansScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _purchasedPlans = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _isEditing = false;


  @override
  void initState() {
    super.initState();
    _loadPurchasedPlans();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadPurchasedPlans() async {
    try {
      setState(() => _isLoading = true);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: user.uid)
          .get();

      final data = snapshot.docs.map((doc) {
        final docData = doc.data();
        return {
          ...docData,
          'id': doc.id,
        };
      }).toList();

      setState(() {
        _purchasedPlans = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });

      if (data.isNotEmpty) {
      //   _showSuccessDialog();
      }
    } catch (e) {
      debugPrint("❌ Error loading purchased plans: $e");
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Error loading plans"),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }
  Future<void> _openFile(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Cannot open plan file"),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _goToRevision(String planId, String nutritionistId) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => MotherPlanRevisionScreen(
            nutritionistId: nutritionistId
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: PBMCTheme.cardColor.withOpacity(0.5),
      highlightColor: PBMCTheme.cardColor.withOpacity(0.8),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            color: PBMCTheme.cardColor,
            child: const SizedBox(
              height: 180,
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment,
            size: 80,
            color: PBMCTheme.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            "No Plans Purchased Yet",
            style: TextStyle(
              fontSize: 18,
              color: PBMCTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Your purchased recovery plans will appear here",
            style: TextStyle(
              color: PBMCTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NutritionistListScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text("Browse Nutritionists"),
          ),
        ],
      ),
    );
  }

  // void _showSuccessDialog() {
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) => Dialog(
  //       backgroundColor: Colors.transparent,
  //       insetPadding: EdgeInsets.all(20),
  //       child: Container(
  //         padding: EdgeInsets.all(24),
  //         decoration: BoxDecoration(
  //           color: PBMCTheme.cardColor,
  //           borderRadius: BorderRadius.circular(20),
  //           boxShadow: [
  //             BoxShadow(
  //               color: Colors.black.withOpacity(0.3),
  //               blurRadius: 20,
  //             ),
  //           ],
  //         ),
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             Container(
  //               width: 80,
  //               height: 80,
  //               decoration: BoxDecoration(
  //                 shape: BoxShape.circle,
  //                 color: PBMCTheme.successColor.withOpacity(0.2),
  //                 border: Border.all(
  //                   color: PBMCTheme.successColor.withOpacity(0.5),
  //                   width: 2,
  //                 ),
  //               ),
  //               child: Icon(
  //                 Icons.check_circle,
  //                 size: 50,
  //                 color: PBMCTheme.successColor,
  //               ),
  //             ),
  //             SizedBox(height: 20),
  //             Text(
  //               'Purchased!',
  //               style: TextStyle(
  //                 fontSize: 22,
  //                 fontWeight: FontWeight.bold,
  //                 color: PBMCTheme.accentColor,
  //               ),
  //             ),
  //             SizedBox(height: 16),
  //             Text(
  //               'Your paln has been successfully saved.',
  //               textAlign: TextAlign.center,
  //               style: TextStyle(
  //                 fontSize: 16,
  //                 color: PBMCTheme.textSecondary,
  //               ),
  //             ),
  //             SizedBox(height: 24),
  //             SizedBox(
  //               width: double.infinity,
  //               child: TextButton(
  //                 style: TextButton.styleFrom(
  //                   foregroundColor: PBMCTheme.accentColor,
  //                   padding: EdgeInsets.symmetric(vertical: 16),
  //                   shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                 ),
  //                 onPressed: () {
  //                   Navigator.pop(context);
  //                   setState(() => _isEditing = false);
  //                 },
  //                 child: Text('OK', style: TextStyle(fontSize: 16)),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PBMCTheme.buildBackground(
        child:AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: _isLoading
                  ? _buildLoadingShimmer()
                  : _purchasedPlans.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                onRefresh: _loadPurchasedPlans,
                backgroundColor: PBMCTheme.cardColor,
                color: PBMCTheme.primaryColor,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _purchasedPlans.length,
                  itemBuilder: (context, index) {
                    final plan = _purchasedPlans[index];
                    final date = plan['timestamp'] != null
                        ? DateFormat.yMMMd().format(plan['timestamp'].toDate())
                        : 'Unknown';

                    return AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, 50 * (1 - _fadeAnimation.value)),
                          child: Opacity(
                            opacity: _fadeAnimation.value,
                            child: child,
                          ),
                        );
                      },
                      child: _buildPlanCard(plan, date, index),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    )
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, String date, int index) {
    return Card(
      elevation: 4,
      margin: EdgeInsets.only(
        bottom: 16,
        top: index == 0 ? 0 : 8,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: PBMCTheme.secondaryColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openFile(plan['fileUrl']),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: PBMCTheme.primaryColor.withOpacity(0.2),
                    child: Icon(
                      Icons.assignment,
                      color: PBMCTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan['planTitle'] ?? 'Untitled Plan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'By ${plan['nutritionistName'] ?? 'Unknown'}',
                          style: TextStyle(
                            color: PBMCTheme.accentColor,
                          ),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Purchased',
                        style: TextStyle(
                          color: PBMCTheme.accentColor,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        date,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Price',
                        style: TextStyle(
                          color: PBMCTheme.accentColor,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'PKR ${plan['price'] ?? 0}',
                        style: TextStyle(
                          color: PBMCTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openFile(plan['fileUrl']),
                      icon: Icon(
                        Icons.visibility,
                        color: PBMCTheme.primaryColor,
                      ),
                      label: Text(
                        "View Plan",
                        style: TextStyle(color: PBMCTheme.primaryColor),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: PBMCTheme.primaryColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _goToRevision(plan['id'], plan['nutritionistId']),
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text(
                        "Revise",
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}