import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shimmer/shimmer.dart';

class MotherRevisionStatusScreen extends StatefulWidget {
  const MotherRevisionStatusScreen({super.key});

  @override
  State<MotherRevisionStatusScreen> createState() => _MotherRevisionStatusScreenState();
}

class _MotherRevisionStatusScreenState extends State<MotherRevisionStatusScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;

  late final AnimationController _ac =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final Animation<double> _fade =
  Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ac, curve: Curves.easeIn));
  late final Animation<double> _scale =
  Tween<double>(begin: .95, end: 1).animate(CurvedAnimation(parent: _ac, curve: Curves.easeOutBack));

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
      final motherId = user.uid;

      final filesSnap = await FirebaseFirestore.instance
          .collection('plan_revision_files')
          .where('motherId', isEqualTo: motherId)
          .get();

      final base = <Map<String, dynamic>>[];
      final revisionIds = <String>{};
      final nutritionistIds = <String>{};

      for (final d in filesSnap.docs) {
        final f = d.data();
        final rid = (f['revisionId'] ?? '').toString();
        final nid = (f['nutritionistId'] ?? '').toString();
        if (rid.isNotEmpty) revisionIds.add(rid);
        if (nid.isNotEmpty) nutritionistIds.add(nid);

        base.add({
          'revisionId': rid,
          'nutritionistId': nid,
          'latestFileUrl': (f['fileUrl'] ?? '').toString(),
          'latestFileTitle': (f['title'] ?? '').toString(),
          'latestFileNotes': (f['notes'] ?? '').toString(),
          'latestFileTime': f['createdAt'],

          'status': 'completed',
          'planTitle': (f['title'] ?? 'Revised Plan').toString(),
          'revisionText': '',
          'nutritionistName': 'Unknown',
          'timestamp': f['createdAt'],
        });
      }

      // 2) Enrich with nutritionist names
      final names = await _fetchNutritionistNames(nutritionistIds);
      for (final m in base) {
        final id = (m['nutritionistId'] ?? '').toString();
        final name = names[id];
        if (name != null && name.isNotEmpty) m['nutritionistName'] = name;
      }

      // 3) Enrich with revision docs (status, planTitle, revisionText, timestamp)
      await _mergeRevisionDocs(base, revisionIds);

      setState(() {
        _items = base;
        _isLoading = false;
      });
    } catch (e) {
      // If anything blows up, still render whatever we got
      setState(() => _isLoading = false);
    }
  }

  Future<void> _mergeRevisionDocs(List<Map<String, dynamic>> base, Set<String> revisionIds) async {
    if (revisionIds.isEmpty) return;
    final ids = revisionIds.toList();

    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, i + (i + 10 <= ids.length ? 10 : ids.length - i));
      final snap = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final doc in snap.docs) {
        final r = doc.data();
        final idx = base.indexWhere((e) => e['revisionId'] == doc.id);
        if (idx == -1) continue;

        base[idx].addAll({
          'status': (r['status'] ?? base[idx]['status']).toString(),
          'planTitle': (r['planTitle'] ?? base[idx]['planTitle']).toString(),
          'revisionText': (r['revisionText'] ?? '').toString(),
          'timestamp': r['timestamp'] ?? base[idx]['timestamp'],

          // if your revision doc already has nutritionistName, prefer it
          if ((r['nutritionistName'] ?? '').toString().isNotEmpty)
            'nutritionistName': (r['nutritionistName'] ?? '').toString(),
        });
      }
    }
  }

  Future<Map<String, String>> _fetchNutritionistNames(Set<String> ids) async {
    if (ids.isEmpty) return {};
    final out = <String, String>{};
    final all = ids.toList();

    for (var i = 0; i < all.length; i += 10) {
      final chunk = all.sublist(i, i + (i + 10 <= all.length ? 10 : all.length - i));

      // 1) try users collection
      final usersSnap = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final d in usersSnap.docs) {
        final data = d.data();
        final f = (data['name'] ?? '').toString().trim();
      }

      // 2) fill missing from doctor-profiles (if you store names there)
      final missing = chunk.where((id) => (out[id] ?? '').isEmpty).toList();
      if (missing.isNotEmpty) {
        // If your doc ID equals doctorId, query by docId; otherwise by doctorId field.
        final profSnap = await FirebaseFirestore.instance
            .collection('doctor-profiles')
            .where('doctorId', whereIn: missing)
            .get();

        for (final d in profSnap.docs) {
          final data = d.data();
          final id = (data['doctorId'] ?? '').toString();
          final f = (data['name'] ?? '').toString().trim();
          final name = [f].where((x) => x.isNotEmpty).join(' ');
          if (id.isNotEmpty && name.isNotEmpty) out[id] = name;
        }
      }
    }

    return out;
  }



  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Cannot open file'), backgroundColor: PBMCTheme.errorColor),
      );
    }
  }

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'completed': return PBMCTheme.successColor;
      case 'in-progress': return PBMCTheme.warningColor;
      case 'pending': return PBMCTheme.secondaryColor;
      case 'rejected': return PBMCTheme.errorColor;
      default: return PBMCTheme.textSecondary;
    }
  }

  IconData _statusIcon(String s) {
    switch (s.toLowerCase()) {
      case 'completed': return Icons.check_circle;
      case 'in-progress': return Icons.autorenew;
      case 'pending': return Icons.access_time;
      case 'rejected': return Icons.cancel;
      default: return Icons.help_outline;
    }
  }

  String _fmt(dynamic ts) {
    try {
      if (ts is Timestamp) return DateFormat('MMM d, y • h:mm a').format(ts.toDate());
      if (ts is String) return DateFormat('MMM d, y • h:mm a').format(DateTime.parse(ts));
    } catch (_) {}
    return 'Date not available';
  }

  Widget _shimmer() => Shimmer.fromColors(
    baseColor: PBMCTheme.cardColor.withOpacity(0.5),
    highlightColor: PBMCTheme.cardColor.withOpacity(0.8),
    child: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (_, __) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        color: PBMCTheme.cardColor,
        child: const SizedBox(height: 150),
      ),
    ),
  );

  Widget _empty() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.assignment_late, size: 80, color: PBMCTheme.textSecondary.withOpacity(0.5)),
        const SizedBox(height: 20),
        Text('No Revised Plans Yet',
            style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text('When a nutritionist uploads a revised plan, it will appear here.',
            style: TextStyle(color: PBMCTheme.textSecondary), textAlign: TextAlign.center),
      ],
    ),
  );

  // ---------- BUILD ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Revision Status', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: PBMCTheme.buildBackground(
        child:AnimatedBuilder(
        animation: _ac,
        builder: (_, __) => Opacity(
          opacity: _fade.value,
          child: Transform.scale(
            scale: _scale.value,
            child: _isLoading
                ? _shimmer()
                : _items.isEmpty
                ? _empty()
                : RefreshIndicator(
              onRefresh: _load,
              backgroundColor: PBMCTheme.cardColor,
              color: PBMCTheme.primaryColor,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (_, i) => _card(_items[i], i),
              ),
            ),
          ),
        ),
      ),
    )
    );
  }

  Widget _card(Map<String, dynamic> it, int index) {
    final status = (it['status'] ?? 'completed').toString();
    final color = _statusColor(status);
    final icon = _statusIcon(status);

    final planTitle = (it['planTitle'] ?? 'Revised Plan').toString();
    final revisionText = (it['revisionText'] ?? '').toString();
    final nutriName = (it['nutritionistName'] ?? 'Unknown').toString();
    final reqDate = _fmt(it['timestamp']);

    final url = (it['latestFileUrl'] ?? '').toString();
    final fileTitle = (it['latestFileTitle'] ?? '').toString();
    final fileNotes = (it['latestFileNotes'] ?? '').toString();
    final fileTime = _fmt(it['latestFileTime']);

    return Card(
      elevation: 4,
      margin: EdgeInsets.only(bottom: 16, top: index == 0 ? 0 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.cardColor.withOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(planTitle,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PBMCTheme.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text('Nutritionist: $nutriName',
                    style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 12)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Text(status.toUpperCase(),
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          ),

          const SizedBox(height: 12),
          if (revisionText.isNotEmpty)
            Text(revisionText, style: TextStyle(color: PBMCTheme.textPrimary)),

          const SizedBox(height: 12),
          Text(reqDate, style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 12)),

          if (url.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: PBMCTheme.secondaryColor.withOpacity(0.2), height: 1),
            const SizedBox(height: 12),
            Text('Latest revised file',
                style: TextStyle(color: PBMCTheme.textPrimary, fontWeight: FontWeight.w600)),
            if (fileTitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(fileTitle, style: TextStyle(color: PBMCTheme.textSecondary)),
              ),
            if (fileNotes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(fileNotes, style: TextStyle(color: PBMCTheme.textSecondary)),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(fileTime, style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 12)),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _open(url),
              icon: Icon(Icons.attachment, color: PBMCTheme.primaryColor),
              label: Text('Open Revised Plan', style: TextStyle(color: PBMCTheme.primaryColor)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                side: BorderSide(color: PBMCTheme.primaryColor),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
