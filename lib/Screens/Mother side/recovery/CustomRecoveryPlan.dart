import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother side/recovery/NutritionList.dart';
import 'package:pbmc/Screens/Mother side/recovery/planRevision.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shimmer/shimmer.dart';

class CustomRecoveryPlansScreen extends StatefulWidget {
  const CustomRecoveryPlansScreen({super.key});

  @override
  State<CustomRecoveryPlansScreen> createState() =>
      _CustomRecoveryPlansScreenState();
}

class _CustomRecoveryPlansScreenState extends State<CustomRecoveryPlansScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = true;

  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final Animation<double> _fade = Tween<double>(begin: 0, end: 1).animate(
    CurvedAnimation(
      parent: _ac,
      curve: const Interval(0, .5, curve: Curves.easeIn),
    ),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: .95,
    end: 1,
  ).animate(CurvedAnimation(parent: _ac, curve: Curves.easeOutBack));

  @override
  void initState() {
    super.initState();
    _load();
    SchedulerBinding.instance.addPostFrameCallback((_) => _ac.forward());
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }

      final snap = await FirebaseFirestore.instance
          .collection('custom_recovery_plan')
          .where('motherId', isEqualTo: user.uid)
          .get();

      final List<Map<String, dynamic>> raw = [];
      final nutritionistIds = <String>{};

      for (final d in snap.docs) {
        final m = d.data();
        final nid = (m['nutritionistId'] ?? '').toString();
        if (nid.isNotEmpty) nutritionistIds.add(nid);

        raw.add({
          'id': d.id,
          'planTitle': (m['title'] ?? 'Custom Plan').toString(),
          'notes': (m['notes'] ?? '').toString(),
          'fileUrl': (m['planUrl'] ?? '').toString(),
          'timestamp': m['createdAt'],
          'status': (m['status'] ?? 'completed').toString(),
          'nutritionistId': nid,
          'requestId': (m['requestId'] ?? '').toString(),
        });
      }

      final names = await _fetchNutritionistNames(nutritionistIds);
      for (final p in raw) {
        final id = (p['nutritionistId'] ?? '').toString();
        p['nutritionistName'] = names[id] ?? 'Unknown';
      }

      setState(() {
        _plans = raw;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error loading custom plans'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  Future<Map<String, String>> _fetchNutritionistNames(Set<String> ids) async {
    if (ids.isEmpty) return {};
    final out = <String, String>{};
    final all = ids.toList();

    for (var i = 0; i < all.length; i += 10) {
      final chunk = all.sublist(
        i,
        i + (i + 10 <= all.length ? 10 : all.length - i),
      );

      final usersSnap = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final d in usersSnap.docs) {
        final data = d.data();
        final f = (data['firstName'] ?? '').toString().trim();
        final l = (data['lastName'] ?? '').toString().trim();
        final dn = (data['displayName'] ?? '').toString().trim();
        final name = [f, l].where((x) => x.isNotEmpty).join(' ');
        out[d.id] = name.isNotEmpty ? name : (dn.isNotEmpty ? dn : '');
      }

      final missing = chunk.where((id) => (out[id] ?? '').isEmpty).toList();
      if (missing.isNotEmpty) {
        final profSnap = await FirebaseFirestore.instance
            .collection('Doctors')
            .where('uid', whereIn: missing)
            .get();

        for (final d in profSnap.docs) {
          final data = d.data();
          final id = (data['uid'] ?? '').toString();
          final name = (data['name'] ?? '').toString().trim();
          if (id.isNotEmpty && name.isNotEmpty) out[id] = name;
        }
      }
    }

    return out;
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cannot open plan file'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  void _goToRevision(String nutritionistId) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) =>
            MotherPlanRevisionScreen(nutritionistId: nutritionistId),
        transitionsBuilder: (_, a, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
    );
  }

  Widget _shimmer() {
    return Shimmer.fromColors(
      baseColor: PBMCTheme.cardColor.withOpacity(0.5),
      highlightColor: PBMCTheme.cardColor.withOpacity(0.8),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        itemBuilder: (_, __) => Card(
          margin: const EdgeInsets.only(bottom: 16),
          color: PBMCTheme.cardColor,
          child: const SizedBox(height: 180),
        ),
      ),
    );
  }

  Widget _empty() {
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
            "No Custom Plans Yet",
            style: TextStyle(
              fontSize: 18,
              color: PBMCTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "When a nutritionist uploads your custom plan, it will appear here.",
            style: TextStyle(color: PBMCTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NutritionistListScreen()),
            ),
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

  String _fmt(dynamic ts) {
    try {
      if (ts is Timestamp) return DateFormat.yMMMd().format(ts.toDate());
      if (ts is String) return DateFormat.yMMMd().format(DateTime.parse(ts));
    } catch (_) {}
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PBMCTheme.buildBackground(
        child: AnimatedBuilder(
          animation: _ac,
          builder: (_, __) => Opacity(
            opacity: _fade.value,
            child: Transform.scale(
              scale: _scale.value,
              child: _isLoading
                  ? _shimmer()
                  : _plans.isEmpty
                  ? _empty()
                  : RefreshIndicator(
                      onRefresh: _load,
                      backgroundColor: PBMCTheme.cardColor,
                      color: PBMCTheme.primaryColor,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _plans.length,
                        itemBuilder: (_, i) {
                          final p = _plans[i];
                          final date = _fmt(p['timestamp']);
                          return AnimatedBuilder(
                            animation: _ac,
                            builder: (_, child) => Transform.translate(
                              offset: Offset(0, 50 * (1 - _fade.value)),
                              child: Opacity(
                                opacity: _fade.value,
                                child: child,
                              ),
                            ),
                            child: _card(p, date, i),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> plan, String date, int index) {
    final status = (plan['status'] ?? 'completed').toString();
    return Card(
      elevation: 4,
      margin: EdgeInsets.only(bottom: 16, top: index == 0 ? 0 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.secondaryColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final url = (plan['fileUrl'] ?? '').toString();
          if (url.isNotEmpty) _openFile(url);
        },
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
                          plan['planTitle'] ?? 'Custom Plan',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.motherTextPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'By ${plan['nutritionistName'] ?? 'Unknown'}',
                          style: const TextStyle(
                            color: PBMCTheme.motherTextPrimary,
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
                        'Uploaded',
                        style: const TextStyle(
                          color: PBMCTheme.motherTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        date,
                        style: const TextStyle(
                          color: PBMCTheme.motherTextPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Status',
                        style: const TextStyle(
                          color: PBMCTheme.motherTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        status.toUpperCase(),
                        style: const TextStyle(
                          color: PBMCTheme.motherTextPrimary,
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
                      onPressed: () {
                        final url = (plan['fileUrl'] ?? '').toString();
                        if (url.isNotEmpty) _openFile(url);
                      },
                      icon: const Icon(
                        Icons.visibility,
                        color: PBMCTheme.motherTextPrimary,
                      ),
                      label: const Text(
                        'View Plan',
                        style: TextStyle(color: PBMCTheme.motherTextPrimary),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(
                          color: PBMCTheme.motherTextPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _goToRevision(
                        (plan['nutritionistId'] ?? '').toString(),
                      ),
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text(
                        'Revise',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.motherPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        shadowColor: PBMCTheme.motherPrimary.withOpacity(0.3),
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
