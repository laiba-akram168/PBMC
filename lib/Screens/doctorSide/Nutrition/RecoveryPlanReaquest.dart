import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../Mother side/recovery/chat.dart';

class RecoveryPlanRequestsScreen extends StatefulWidget {
  final String nutritionistId;
  final String nutritionistName;

  const RecoveryPlanRequestsScreen({
    super.key,
    required this.nutritionistId,
    required this.nutritionistName,
  });

  @override
  State<RecoveryPlanRequestsScreen> createState() =>
      _RecoveryPlanRequestsScreenState();
}

class _RecoveryPlanRequestsScreenState extends State<RecoveryPlanRequestsScreen> {
  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('recovery_requests')
          .where('nutritionistId', isEqualTo: widget.nutritionistId)
          .orderBy('requestDate', descending: true)
          .get();

      final data = snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();

      setState(() {
        _requests = data;
        _isLoading = false;
        _hasError = false;
      });
    } catch (e) {
      print("Error fetching requests: $e");
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _updateRequestStatus(Map<String, dynamic> request, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('recovery_requests')
          .doc(request['id'])
          .update({
        'status': status,
        'updatedAt': Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request $status successfully'),
          backgroundColor: status == 'accepted'
              ? PBMCTheme.successColor
              : PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      if (status == 'accepted') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MotherDoctorChatScreen(
              doctorId: widget.nutritionistId,
              doctorName: widget.nutritionistName,
              motherId: request['motherId'],
              motherName: request['motherName'],
            ),
          ),
        );
        _loadRequests();
      } else {
        _loadRequests();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating request: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  void _handleAction(Map<String, dynamic> request, String action) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                action == 'accept' ? Iconsax.tick_circle : Iconsax.close_circle,
                size: 60,
                color: action == 'accept'
                    ? PBMCTheme.successColor
                    : PBMCTheme.errorColor,
              ),
              const SizedBox(height: 16),
              Text(
                'Confirm $action',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to $action this request?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: PBMCTheme.primaryColor),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _updateRequestStatus(
                          request,
                          action == 'accept' ? 'accepted' : 'rejected'
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: action == 'accept'
                          ? PBMCTheme.successColor
                          : PBMCTheme.errorColor,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      action == 'accept' ? 'Accept' : 'Reject',
                      style: const TextStyle(color: Colors.white),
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

  Widget _statusBadge(String status) {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (status) {
      case 'accepted':
        bgColor = PBMCTheme.successColor.withOpacity(0.2);
        textColor = PBMCTheme.successColor;
        icon = Iconsax.tick_circle;
        break;
      case 'rejected':
        bgColor = PBMCTheme.errorColor.withOpacity(0.2);
        textColor = PBMCTheme.errorColor;
        icon = Iconsax.close_circle;
        break;
      case 'in-progress':
        bgColor = PBMCTheme.primaryColor.withOpacity(0.2);
        textColor = PBMCTheme.primaryColor;
        icon = Iconsax.clock;
        break;
      default:
        bgColor = PBMCTheme.warningColor.withOpacity(0.2);
        textColor = PBMCTheme.warningColor;
        icon = Iconsax.timer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            status.toUpperCase(),
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: textColor
            ),
          ),
        ],
      ),
    );
  }

  void _viewRequestDetails(Map<String, dynamic> request) {
    showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => Container(
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: PBMCTheme.primaryColor.withOpacity(0.1),
                        radius: 30,
                        child: Text(
                          request['motherName']
                              .toString()
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request['motherName'],
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                            Text(
                              _formatDate(request['requestDate']),
                              style: TextStyle(
                                color: PBMCTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _statusBadge(request['status']),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "HEALTH GOALS",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textSecondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (request['healthGoals'] is List)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: (request['healthGoals'] as List).map((goal) => Chip(
                        label: Text(goal.toString()),
                        backgroundColor: PBMCTheme.primaryColor.withOpacity(0.1),
                        labelStyle: TextStyle(
                          color: PBMCTheme.primaryColor,
                        ),
                      )).toList(),
                    )
                  else
                    Chip(
                      label: Text(request['healthGoals'].toString()),
                      backgroundColor: PBMCTheme.primaryColor.withOpacity(0.1),
                      labelStyle: TextStyle(
                        color: PBMCTheme.primaryColor,
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    "ADDITIONAL DETAILS",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textSecondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: PBMCTheme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: PBMCTheme.secondaryColor.withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      request['additionalDetails'] ?? 'No additional details provided',
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (request['status'] == 'pending') ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _handleAction(request, 'reject'),
                            icon: const Icon(Iconsax.close_circle),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: PBMCTheme.errorColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _handleAction(request, 'accept'),
                            icon: const Icon(Iconsax.tick_circle),
                            label: const Text('Accept'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PBMCTheme.successColor,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
        )
    );
    }

  String _formatDate(dynamic requestDate) {
    try {
      if (requestDate is Timestamp) {
        return DateFormat('MMM d, y • h:mm a').format(requestDate.toDate());
      } else if (requestDate is String) {
        return DateFormat('MMM d, y • h:mm a').format(DateTime.parse(requestDate));
      } else {
        return 'Unknown date';
      }
    } catch (e) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Recovery Plan Requests'),
        centerTitle: true,
        backgroundColor: PBMCTheme.primaryColor,
        foregroundColor: PBMCTheme.accentColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Iconsax.refresh),
            onPressed: _loadRequests,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
        child: CircularProgressIndicator(
          color: PBMCTheme.primaryColor,
        ),
      )
          : _hasError
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Iconsax.warning_2,
              size: 48,
              color: PBMCTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load requests',
              style: TextStyle(
                fontSize: 18,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadRequests,
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : _requests.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Iconsax.note_remove,
              size: 48,
              color: PBMCTheme.secondaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No requests yet',
              style: TextStyle(
                fontSize: 18,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When mothers request plans, they\'ll appear here',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadRequests,
        color: PBMCTheme.primaryColor,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _requests.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final request = _requests[index];
            return Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _viewRequestDetails(request),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: PBMCTheme.primaryColor.withOpacity(0.1),
                        radius: 24,
                        child: Text(
                          request['motherName']
                              .toString()
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request['motherName'],
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              request['healthGoals'] is List
                                  ? (request['healthGoals'] as List).join(', ')
                                  : request['healthGoals'].toString(),
                              style: TextStyle(
                                fontSize: 14,
                                color: PBMCTheme.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(request['requestDate']),
                              style: TextStyle(
                                fontSize: 12,
                                color: PBMCTheme.textSecondary.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _statusBadge(request['status']),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}