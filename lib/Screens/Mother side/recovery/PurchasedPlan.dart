import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/NutritionList.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/planRevision.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/NutritionChatScreen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/animation.dart';
import 'package:shimmer/shimmer.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class PurchasedPlansScreen extends StatefulWidget {
  const PurchasedPlansScreen({super.key});

  @override
  State<PurchasedPlansScreen> createState() => _PurchasedPlansScreenState();
}

class _PurchasedPlansScreenState extends State<PurchasedPlansScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _purchasedPlans = [];
  bool _isLoading = true;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _purchasedSub;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  // Removed unused editing flag - kept UI simple and focused on purchased plans

  @override
  void initState() {
    super.initState();
    // Use a real-time listener so purchases show up immediately after they're saved
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _purchasedSub = FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: user.uid)
          .snapshots()
          .listen(
            (snapshot) {
              final data = snapshot.docs.map((doc) {
                final docData = doc.data();
                return {...docData, 'id': doc.id};
              }).toList();

              if (mounted) {
                setState(() {
                  _purchasedPlans = data.cast<Map<String, dynamic>>();
                  _isLoading = false;
                });
              }
            },
            onError: (e) {
              debugPrint('Purchased plans listener error: $e');
              if (mounted) setState(() => _isLoading = false);
            },
          );
    } else {
      _loadPurchasedPlans();
    }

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
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _purchasedSub?.cancel();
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
        return {...docData, 'id': doc.id};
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

  Future<void> _openFile(String url, String planId) async {
    // Verify payment status before opening
    try {
      final purchaseDoc = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .where('planId', isEqualTo: planId)
          .where('paymentStatus', isEqualTo: 'paid')
          .limit(1)
          .get();

      if (purchaseDoc.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("This plan has not been paid for"),
            backgroundColor: PBMCTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }

      final uri = Uri.tryParse(url);
      if (uri == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Invalid file URL"),
            backgroundColor: PBMCTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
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
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  void _goToRevision(String planId, String nutritionistId) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MotherPlanRevisionScreen(
              nutritionistId: nutritionistId,
              planId: planId,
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
            child: const SizedBox(height: 180),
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
            style: TextStyle(color: PBMCTheme.textSecondary),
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
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Purchased Plans',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: AnimatedBuilder(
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
                                ? DateFormat.yMMMd().format(
                                    plan['timestamp'].toDate(),
                                  )
                                : 'Unknown';

                            return AnimatedBuilder(
                              animation: _animationController,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(
                                    0,
                                    50 * (1 - _fadeAnimation.value),
                                  ),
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
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, String date, int index) {
    return Card(
      elevation: 6,
      margin: EdgeInsets.only(bottom: 16, top: index == 0 ? 0 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              PBMCTheme.secondaryColor.withOpacity(0.95),
              PBMCTheme.primaryColor.withOpacity(0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: PBMCTheme.primaryColor.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openFile(plan['fileUrl'], plan['planId']),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Iconsax.document_text,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan['planTitle'] ?? 'Untitled Plan',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Iconsax.user,
                                size: 14,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'By ${plan['nutritionistName'] ?? 'Unknown'}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Iconsax.calendar,
                                size: 14,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Purchased',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Iconsax.dollar_circle,
                                size: 14,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Price',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'PKR ${plan['price'] ?? 0}',
                              style: const TextStyle(
                                color: PBMCTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _openFile(plan['fileUrl'], plan['planId']),
                        icon: const Icon(
                          Iconsax.eye,
                          color: Colors.white,
                          size: 20,
                        ),
                        label: const Text(
                          "View",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _goToRevision(plan['id'], plan['nutritionistId']),
                        icon: const Icon(
                          Iconsax.edit,
                          color: PBMCTheme.primaryColor,
                          size: 20,
                        ),
                        label: const Text(
                          "Revise",
                          style: TextStyle(
                            color: PBMCTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B6B9A), Color(0xFF9B7AAB)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NutritionChatScreen(
                            nutritionistId: plan['nutritionistId'],
                            nutritionistName:
                                plan['nutritionistName'] ?? 'Nutritionist',
                            planId: plan['planId'],
                            planTitle: plan['planTitle'],
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Iconsax.message,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: const Text(
                      "Chat with Nutritionist",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
