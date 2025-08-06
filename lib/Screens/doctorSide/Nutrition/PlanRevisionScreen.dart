
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class PlanRevisionScreen extends StatefulWidget {
  final String doctorId;

  const PlanRevisionScreen({super.key, required this.doctorId});

  @override
  State<PlanRevisionScreen> createState() => _PlanRevisionScreenState();
}

class _PlanRevisionScreenState extends State<PlanRevisionScreen> {
  List<Map<String, dynamic>> _revisions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRevisions();
  }

  Future<void> _loadRevisions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .where('nutritionistId', isEqualTo: widget.doctorId)
          .orderBy('timestamp', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();

      setState(() {
        _revisions = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching revisions: \$e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(String revisionId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('plan_revisions')
          .doc(revisionId)
          .update({'status': newStatus});
      _loadRevisions();
    } catch (e) {
      print("Error updating revision status: \$e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan Revision Requests')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _revisions.isEmpty
          ? const Center(child: Text('No revision requests found.'))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _revisions.length,
        itemBuilder: (context, index) {
          final revision = _revisions[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text("Request from ${revision['motherName']}"),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text("Message: ${revision['revisionText']}"),
                  const SizedBox(height: 4),
                  Text("Status: ${revision['status']}", style: TextStyle(color: PBMCTheme.textSecondary)),
                ],
              ),
              trailing: revision['status'] == 'pending'
                  ? ElevatedButton(
                onPressed: () => _updateStatus(revision['id'], 'completed'),
                style: ElevatedButton.styleFrom(backgroundColor: PBMCTheme.primaryColor),
                child: const Text('Mark Complete'),
              )
                  : const Icon(Icons.check_circle, color: Colors.green),
            ),
          );
        },
      ),
    );
  }
}
