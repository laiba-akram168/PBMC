import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

import '../../../constants/pbmc_theme.dart';

class CustomPlansListScreen extends StatefulWidget {
  final String nutritionistId;
  const CustomPlansListScreen({super.key, required this.nutritionistId});

  @override
  State<CustomPlansListScreen> createState() => _CustomPlansListScreenState();
}

class _CustomPlansListScreenState extends State<CustomPlansListScreen> {
  bool _loading = true;
  bool _error = false;
  List<Map<String, dynamic>> _plans = [];
  final Map<String, Map<String, dynamic>> _motherCache = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
      _plans = [];
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection('custom_recovery_plan')
          .where('nutritionistId', isEqualTo: widget.nutritionistId)
          .get();

      final raw = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();

      for (final p in raw) {
        final motherId = (p['motherId'] ?? '').toString();
        if (motherId.isNotEmpty && !_motherCache.containsKey(motherId)) {
          _motherCache[motherId] = await _fetchMother(motherId);
        }
        p['motherProfile'] = _motherCache[motherId];
      }

      setState(() {
        _plans = raw;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<Map<String, dynamic>> _fetchMother(String motherId) async {
    Map<String, dynamic> m = {};
    try {
      final mp = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(motherId)
          .get();
      if (mp.exists) {
        final d = (mp.data() ?? {}) as Map<String, dynamic>;
        m = {
          'name': _name(d) ?? d['name'] ?? 'Mother',
          'imageUrl': d['imageUrl'],
        };
      } else {
        final u = await FirebaseFirestore.instance
            .collection('users')
            .doc(motherId)
            .get();
        if (u.exists) {
          final d = (u.data() ?? {}) as Map<String, dynamic>;
          m = {
            'name': _name(d) ?? d['name'] ?? 'Mother',
            'imageUrl': d['imageUrl'],
          };
        }
      }
    } catch (_) {}
    m['name'] ??= 'Mother';
    return m;
  }

  String? _name(Map<String, dynamic> d) {
    final f = (d['firstName'] ?? '').toString().trim();
    final l = (d['lastName'] ?? '').toString().trim();
    if (f.isEmpty && l.isEmpty) return null;
    return [f, l].where((x) => x.isNotEmpty).join(' ');
  }

  String _fmt(dynamic ts) {
    try {
      if (ts is Timestamp)
        return DateFormat('MMM d, y • h:mm a').format(ts.toDate());
      if (ts is String)
        return DateFormat('MMM d, y • h:mm a').format(DateTime.parse(ts));
    } catch (_) {}
    return 'Unknown date';
  }

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri))
      await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _markDelivered(String planId) async {
    try {
      await FirebaseFirestore.instance
          .collection('custom_recovery_plan')
          .doc(planId)
          .update({'status': 'delivered', 'deliveredAt': Timestamp.now()});
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Marked delivered')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Custom Recovery Plans',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: PBMCTheme.motherPrimary,
                ),
              )
            : _error
            ? _errorView()
            : _plans.isEmpty
            ? _emptyView()
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _plans.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _card(_plans[i]),
                ),
              ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> p) {
    final mother = (p['motherProfile'] ?? {}) as Map<String, dynamic>;
    final name = (mother['name'] ?? 'Mother').toString();
    final img = (mother['imageUrl'] ?? '').toString();

    final title = (p['title'] ?? 'Custom Recovery Plan').toString();
    final notes = (p['notes'] ?? '').toString();
    final date = _fmt(p['createdAt']);
    final status = (p['status'] ?? 'completed').toString();
    Color statusColor = status == 'delivered'
        ? PBMCTheme.successColor
        : PBMCTheme.motherPrimary;

    return Card(
      color: PBMCTheme.motherDark,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (img.isNotEmpty)
                  CircleAvatar(radius: 22, backgroundImage: NetworkImage(img))
                else
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.12),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'M',
                      style: TextStyle(
                        color: PBMCTheme.motherPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Iconsax.calendar,
                            size: 14,
                            color: Colors.white.withOpacity(0.7),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            date,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                notes,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  height: 1.25,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _open((p['planUrl'] ?? '').toString()),
                  icon: const Icon(Iconsax.link_21),
                  label: const Text('Open Plan'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: PBMCTheme.motherPrimary),
                    foregroundColor: PBMCTheme.motherPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                if (status != 'delivered')
                  ElevatedButton.icon(
                    onPressed: () => _markDelivered(p['id'].toString()),
                    icon: const Icon(Iconsax.tick_circle),
                    label: const Text('Mark Delivered'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.successColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyView() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Iconsax.document_favorite,
            size: 52,
            color: PBMCTheme.motherTextSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            'No custom plans yet',
            style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'When you upload a plan for a mother, it will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PBMCTheme.textSecondary),
          ),
        ],
      ),
    ),
  );

  Widget _errorView() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Iconsax.warning_2, size: 48, color: PBMCTheme.errorColor),
        const SizedBox(height: 12),
        Text(
          'Failed to load plans',
          style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 18),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _load,
          style: ElevatedButton.styleFrom(
            backgroundColor: PBMCTheme.motherPrimary,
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
