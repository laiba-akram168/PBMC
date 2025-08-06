
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class MotherFeedbackScreen extends StatefulWidget {
  final String doctorId;

  const MotherFeedbackScreen({super.key, required this.doctorId});

  @override
  State<MotherFeedbackScreen> createState() => _MotherFeedbackScreenState();
}

class _MotherFeedbackScreenState extends State<MotherFeedbackScreen> {
  List<Map<String, dynamic>> _feedbacks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFeedback();
  }

  Future<void> _loadFeedback() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('feedback')
          .where('nutritionistId', isEqualTo: widget.doctorId)
          .orderBy('timestamp', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => doc.data()).toList();
      setState(() {
        _feedbacks = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading feedback: \$e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mother Feedback')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _feedbacks.isEmpty
          ? const Center(child: Text("No feedback available."))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _feedbacks.length,
        itemBuilder: (context, index) {
          final feedback = _feedbacks[index];
          final date = DateFormat.yMMMd().format(feedback['timestamp'].toDate());
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(child: Text(feedback['name'][0])),
              title: Text(feedback['name']),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(feedback['comment'], style: TextStyle(color: PBMCTheme.textSecondary)),
                  Text(date, style: TextStyle(fontSize: 12, color: PBMCTheme.textSecondary)),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 18),
                  Text(feedback['rating'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
