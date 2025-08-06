
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class EarningScreen extends StatefulWidget {
  final String doctorId;

  const EarningScreen({super.key, required this.doctorId});

  @override
  State<EarningScreen> createState() => _EarningScreenState();
}

class _EarningScreenState extends State<EarningScreen> {
  List<Map<String, dynamic>> _earnings = [];
  double _totalEarnings = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where('nutritionistId', isEqualTo: widget.doctorId)
          .where('status', isEqualTo: 'completed')
          .orderBy('timestamp', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => doc.data()).toList();
      final parsed = data.cast<Map<String, dynamic>>();

      final total = parsed.fold<double>(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

      setState(() {
        _earnings = parsed;
        _totalEarnings = total;
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading earnings: \$e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text("Total Earnings: \$PKR{_totalEarnings.toStringAsFixed(2)}",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PBMCTheme.primaryColor)),
          ),
          Expanded(
            child: _earnings.isEmpty
                ? const Center(child: Text("No earnings found."))
                : ListView.builder(
              itemCount: _earnings.length,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemBuilder: (context, index) {
                final item = _earnings[index];
                final date = DateFormat.yMMMd().format(item['timestamp'].toDate());
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.payment),
                    title: Text("Amount: \$PKR{item['amount']}"),
                    subtitle: Text("Received on $date"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
