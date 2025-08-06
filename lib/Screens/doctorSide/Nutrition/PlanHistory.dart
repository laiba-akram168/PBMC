
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class PlanHistoryScreen extends StatefulWidget {
  const PlanHistoryScreen({super.key});

  @override
  State<PlanHistoryScreen> createState() => _PlanHistoryScreenState();
}

class _PlanHistoryScreenState extends State<PlanHistoryScreen> {
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('recovery_plans')
          .orderBy('createdAt', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => doc.data()).toList();

      setState(() {
        _plans = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching plans: \$e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recovery Plan History')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _plans.isEmpty
          ? const Center(child: Text('No recovery plans found.'))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _plans.length,
        itemBuilder: (context, index) {
          final plan = _plans[index];
          final formattedDate = DateFormat.yMMMd().format(plan['createdAt'].toDate());
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text(plan['planTitle'], style: TextStyle(color: PBMCTheme.textPrimary)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("File: ${plan['fileName']}", style: TextStyle(color: PBMCTheme.textSecondary)),
                  Text("Uploaded on: $formattedDate", style: TextStyle(color: PBMCTheme.textSecondary)),
                  Text("Price: \$${plan['price']}", style: TextStyle(color: PBMCTheme.textSecondary)),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.download),
                color: PBMCTheme.primaryColor,
                onPressed: () async {
                  final Uri url = Uri.parse(plan['fileUrl']);
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
