import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/Earning.dart';
import 'package:pbmc/Screens/doctorSide/Nutrition/PlanRevisionScreen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'Notification.dart';
import 'PlanHistory.dart';
import 'UploadRecoveryPlanScreen.dart';
import 'ChatListScreen.dart';
import 'PurchaseHistoryScreen.dart';

class NutritionistDashboardScreen extends StatefulWidget {
  const NutritionistDashboardScreen({super.key});

  @override
  State<NutritionistDashboardScreen> createState() =>
      _NutritionistDashboardScreenState();
}

class _NutritionistDashboardScreenState
    extends State<NutritionistDashboardScreen>
    with SingleTickerProviderStateMixin {
  String _doctorId = '';

  // KPIs
  int totalPlans = 0;
  int completedPlans = 0;
  int pendingPlans = 0;
  double avgRating = 0;

  List<Map<String, dynamic>> feedbacks = [];

  late final AnimationController _animationController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _fadeAnimation = Tween<double>(begin: 0, end: 1)
      .animate(
        CurvedAnimation(
          parent: _animationController,
          curve: const Interval(0, .5, curve: Curves.easeIn),
        ),
      );
  late final Animation<double> _scaleAnimation =
      Tween<double>(begin: 0.95, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutBack,
        ),
      );

  StreamSubscription? _feedbackSub;
  StreamSubscription? _customPlansSub;
  StreamSubscription? _recoveryPlansSub;
  StreamSubscription? _requestsSub;
  StreamSubscription? _revisionsSub;

  int _customTotal = 0, _customCompleted = 0;
  int _recoveryTotal = 0, _recoveryCompleted = 0;

  int _pendingRequests = 0;
  int _pendingOrInprogRevisions = 0;

  int _unreadChatCount = 0;
  StreamSubscription? _chatsSub;

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    _fetchDoctorId();
  }

  Future<void> _fetchDoctorId() async {
    final user = FirebaseAuth.instance.currentUser;
    print('=== Dashboard Init ===');
    print('Current User: ${user?.uid}');
    if (user == null) {
      print('⚠️ No user logged in!');
      return;
    }
    setState(() => _doctorId = user.uid);
    print('Doctor ID set to: $_doctorId');
    _attachRealtime();
  }

  bool _isDone(dynamic status) {
    final v = status?.toString().toLowerCase().trim() ?? '';
    return v == 'completed' || v == 'delivered';
  }

  void _attachRealtime() {
    _feedbackSub?.cancel();
    _feedbackSub = FirebaseFirestore.instance
        .collection('doctor_feedback')
        .where('doctorId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) {
          final list = <Map<String, dynamic>>[];
          double sum = 0;
          int count = 0;

          for (final d in qs.docs) {
            final m = d.data();

            final raw = m['rating'];
            final r = raw is num
                ? raw.toDouble()
                : double.tryParse('$raw') ?? 0.0;
            sum += r;
            count++;

            list.add({
              'motherName': (m['motherName'] ?? 'Mother').toString(),
              'comment': (m['comment'] ?? '').toString(),
              'rating': r,
              'timestamp': m['timestamp'],
            });
          }

          setState(() {
            feedbacks = list;
            avgRating = count == 0 ? 0 : sum / count;
          });
        });

    _customPlansSub?.cancel();
    _customPlansSub = FirebaseFirestore.instance
        .collection('custom_recovery_plan')
        .where('nutritionistId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) {
          print('=== Custom Plans Query ===');
          print('Doctor ID: $_doctorId');
          print('Documents found: ${qs.size}');
          _customTotal = qs.size;
          _customCompleted = qs.docs.where((d) => _isDone(d['status'])).length;
          _recomputePlans();
        });
    _recoveryPlansSub?.cancel();
    _recoveryPlansSub = FirebaseFirestore.instance
        .collection('recovery_plans') // keep if your collection is named this
        .where('doctorId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) {
          print('=== Recovery Plans Query ===');
          print('Doctor ID: $_doctorId');
          print('Documents found: ${qs.size}');
          for (var doc in qs.docs) {
            print(
              'Plan ID: ${doc.id}, doctorId: ${doc['doctorId']}, title: ${doc['planTitle']}',
            );
          }
          _recoveryTotal = qs.size;
          _recoveryCompleted = qs.docs
              .where((d) => _isDone(d['status']))
              .length;
          _recomputePlans();
        });
    _requestsSub?.cancel();
    _requestsSub = FirebaseFirestore.instance
        .collection('recovery_requests')
        .where('nutritionistId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) {
          _pendingRequests = qs.docs
              .where(
                (d) =>
                    (d['status'] ?? '').toString().toLowerCase() == 'pending',
              )
              .length;
          _recomputePending();
        });

    // -------- Revisions waiting / in-progress --------
    _revisionsSub?.cancel();
    _revisionsSub = FirebaseFirestore.instance
        .collection('plan_revisions')
        .where('nutritionistId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) {
          final pend = qs.docs
              .where(
                (d) =>
                    (d['status'] ?? '').toString().toLowerCase() == 'pending',
              )
              .length;
          final inprog = qs.docs
              .where(
                (d) =>
                    (d['status'] ?? '').toString().toLowerCase() ==
                    'in-progress',
              )
              .length;
          _pendingOrInprogRevisions = pend + inprog;
          _recomputePending();
        });

    // -------- Unread chat messages --------
    _chatsSub?.cancel();
    _chatsSub = FirebaseFirestore.instance
        .collection('nutrition_chats')
        .where('nutritionistId', isEqualTo: _doctorId)
        .snapshots()
        .listen((qs) async {
          int totalUnread = 0;
          for (final chatDoc in qs.docs) {
            final messagesSnapshot = await chatDoc.reference
                .collection('messages')
                .where('receiverId', isEqualTo: _doctorId)
                .where('read', isEqualTo: false)
                .get();
            totalUnread += messagesSnapshot.docs.length;
          }
          if (mounted) {
            setState(() => _unreadChatCount = totalUnread);
          }
        });
  }

  void _recomputePlans() {
    print('=== Recompute Plans ===');
    print('Custom Total: $_customTotal, Custom Completed: $_customCompleted');
    print(
      'Recovery Total: $_recoveryTotal, Recovery Completed: $_recoveryCompleted',
    );
    setState(() {
      totalPlans = _customTotal + _recoveryTotal;
      completedPlans = _customCompleted + _recoveryCompleted;
    });
    print('Total Plans: $totalPlans, Completed Plans: $completedPlans');
  }

  void _recomputePending() {
    setState(() {
      pendingPlans = _pendingRequests + _pendingOrInprogRevisions;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _feedbackSub?.cancel();
    _customPlansSub?.cancel();
    _recoveryPlansSub?.cancel();
    _requestsSub?.cancel();
    _revisionsSub?.cancel();
    _chatsSub?.cancel();
    super.dispose();
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildKPISection(),
                      const SizedBox(height: 24),
                      _buildFeedbackCarousel(),
                      const SizedBox(height: 24),
                      _buildQuickActions(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Nutritionist Dashboard',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: const Color.fromARGB(255, 1, 70, 39),
          ),
        ),
        Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Iconsax.message),
                  color: const Color.fromARGB(255, 2, 70, 39),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NutritionistChatListScreen(),
                      ),
                    );
                  },
                ),
                if (_unreadChatCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: PBMCTheme.scaffoldBackground,
                          width: 2,
                        ),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Center(
                        child: Text(
                          _unreadChatCount > 99
                              ? '99+'
                              : _unreadChatCount.toString(),
                          style: const TextStyle(
                            color: PBMCTheme.motherTextPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.notifications),
              color: PBMCTheme.motherTextPrimary,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        NutritionistNotificationScreen(doctorId: _doctorId),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKPISection() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      children: [
        _kpi(
          'Total Plans',
          '$totalPlans',
          Icons.assignment,
          PBMCTheme.motherTextPrimary,
        ),
        _kpi(
          'Pending Requests',
          '$pendingPlans',
          Icons.pending_actions,
          PBMCTheme.warningColor,
        ),
        _kpi(
          'Completed Plans',
          '$completedPlans',
          Icons.check_circle,
          PBMCTheme.successColor,
        ),
        _kpi(
          'Avg. Rating',
          avgRating.toStringAsFixed(1),
          Icons.star,
          PBMCTheme.motherTextPrimary,
        ),
      ],
    );
  }

  Widget _kpi(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: PBMCTheme.motherDark,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCarousel() {
    if (feedbacks.isEmpty) {
      return Text(
        "No recent feedback found",
        style: TextStyle(color: const Color.fromARGB(255, 2, 70, 39)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Feedback',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: const Color.fromARGB(255, 255, 255, 255),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: feedbacks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _feedbackCard(feedbacks[i]),
          ),
        ),
      ],
    );
  }

  Widget _feedbackCard(Map<String, dynamic> f) {
    final name = (f['motherName'] ?? 'Mother').toString();
    final comment = (f['comment'] ?? '').toString();
    final rating = (f['rating'] ?? 0.0) is num
        ? (f['rating'] as num).toDouble()
        : 0.0;

    return SizedBox(
      width: 260,
      child: Card(
        elevation: 3,
        color: PBMCTheme.motherDark.withOpacity(0.75),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(.15),
                    child: Text(
                      name.isNotEmpty ? name[0] : 'M',
                      style: TextStyle(
                        color: PBMCTheme.motherPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(Icons.star, color: Colors.amber, size: 18),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(color: PBMCTheme.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                comment.isEmpty ? 'No comment' : comment,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- QUICK ACTIONS ----------
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: PBMCTheme.motherTextPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 2.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _action('Plan Revision', Icons.edit, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlanRevisionScreen(doctorId: _doctorId),
                ),
              );
            }),
            _action('Earning', Icons.list_alt, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DoctorEarningScreen(doctorId: _doctorId),
                ),
              );
            }),
            _action('Upload Plan', Icons.upload, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const UploadRecoveryPlanScreen(),
                ),
              );
            }),
            _action('View History', Icons.history, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlanHistoryScreen()),
              );
            }),
            _action('Purchase History', Icons.shopping_bag, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurchaseHistoryScreen(),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _action(String label, IconData icon, VoidCallback onPressed) {
    return ElevatedButton.icon(
      icon: Icon(icon, size: 20),
      label: Text(label),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: PBMCTheme.motherTextPrimary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shadowColor: PBMCTheme.motherPrimary.withOpacity(0.3),
      ),
    );
  }
}
