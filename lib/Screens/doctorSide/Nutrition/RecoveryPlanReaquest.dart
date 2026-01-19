import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/utils/push_notification_helper.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import 'CustomRecoveryPlan.dart';
import 'CustomRecoveryPlanList.dart';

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

class _RecoveryPlanRequestsScreenState
    extends State<RecoveryPlanRequestsScreen> {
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
          .get();

      final data = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      setState(() {
        _requests = data;
        _isLoading = false;
        _hasError = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _updateRequestStatus(
    Map<String, dynamic> request,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('recovery_requests')
          .doc(request['id'])
          .update({
            'status': status,
            'updatedAt': Timestamp.now(),
            if (request['requestId'] == null)
              'requestId': request['id'], // nice-to-have
          });

      // 📱 Send notification to mother about status change
      final motherId = (request['motherId'] ?? '').toString();
      if (motherId.isNotEmpty &&
          (status == 'in-progress' || status == 'rejected')) {
        try {
          await PushNotificationHelper.notifyMotherRecoveryStatus(
            motherId: motherId,
            status: status,
            nutritionistName: widget.nutritionistName,
          );
          print('✅ Status notification sent to mother');
        } catch (notifError) {
          print('⚠️ Failed to send status notification: $notifError');
        }
      }

      // If moved to in-progress, jump straight to upload screen
      if (status == 'in-progress') {
        if (motherId.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Request missing motherId')),
          );
        } else {
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CustomPlanUploadScreen(
                requestId: request['id'],
                motherId: motherId,
                nutritionistId: widget.nutritionistId,
              ),
            ),
          );
        }
      }

      if (!mounted) return;
      _loadRequests();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request $status'),
          backgroundColor: status == 'in-progress'
              ? PBMCTheme.motherPrimary
              : status == 'rejected'
              ? PBMCTheme.errorColor
              : PBMCTheme.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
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
            color: PBMCTheme.motherDark,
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
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: PBMCTheme.motherPrimary),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _updateRequestStatus(
                        request,
                        action == 'accept' ? 'in-progress' : 'rejected',
                      ); // 👈 change
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: action == 'accept'
                          ? PBMCTheme.successColor
                          : PBMCTheme.errorColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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

  void _viewRequestDetails(Map<String, dynamic> request) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: PBMCTheme.motherDark,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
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
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
                    radius: 30,
                    child: Text(
                      (request['motherName'] ?? 'M')
                          .toString()
                          .substring(0, 1)
                          .toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.motherPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request['motherName'] ?? 'Mother',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                        Text(
                          _formatDate(request['requestDate']),
                          style: TextStyle(color: PBMCTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  _statusPill(request['status']),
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
                  children: (request['healthGoals'] as List)
                      .map(
                        (g) => Chip(
                          label: Text(g.toString()),
                          backgroundColor: PBMCTheme.motherPrimary.withOpacity(
                            0.1,
                          ),
                          labelStyle: TextStyle(color: PBMCTheme.motherPrimary),
                        ),
                      )
                      .toList(),
                )
              else
                Chip(
                  label: Text(request['healthGoals'].toString()),
                  backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
                  labelStyle: TextStyle(color: PBMCTheme.motherPrimary),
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: PBMCTheme.motherDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PBMCTheme.motherTextSecondary.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  request['additionalDetails'] ??
                      'No additional details provided',
                  style: TextStyle(color: PBMCTheme.textPrimary),
                ),
              ),
              const SizedBox(height: 24),

              if (request['status'] == 'in-progress') ...[
                ElevatedButton.icon(
                  onPressed: () {
                    final motherId = (request['motherId'] ?? '').toString();
                    if (motherId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Request missing motherId'),
                        ),
                      );
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomPlanUploadScreen(
                          requestId: request['id'],
                          motherId: motherId,
                          nutritionistId: widget.nutritionistId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Iconsax.document_upload),
                  label: const Text('Upload Custom Plan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.motherPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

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
    );
  }

  String _formatDate(dynamic requestDate) {
    try {
      if (requestDate is Timestamp) {
        return DateFormat('MMM d, y • h:mm a').format(requestDate.toDate());
      } else if (requestDate is String) {
        return DateFormat(
          'MMM d, y • h:mm a',
        ).format(DateTime.parse(requestDate));
      } else {
        return 'Unknown date';
      }
    } catch (_) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        title: const Text(
          'Plan Requests',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Uploaded Plans',
            icon: const Icon(Iconsax.document_text, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CustomPlansListScreen(
                    nutritionistId: widget.nutritionistId,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _isLoading
            ? Center(
                child: CircularProgressIndicator(color: PBMCTheme.motherPrimary),
              )
            : _hasError
            ? _buildErrorState()
            : _requests.isEmpty
            ? _buildEmptyState()
            : _buildRequestList(),
      ),
    );
  }

  Widget _buildRequestList() {
    return RefreshIndicator(
      onRefresh: _loadRequests,
      color: PBMCTheme.motherPrimary,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _requests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _buildRequestCard(_requests[i]),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final date = _formatDate(request['requestDate']);
    final goals = request['healthGoals'] is List
        ? (request['healthGoals'] as List).join(', ')
        : request['healthGoals'].toString();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _viewRequestDetails(request),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                PBMCTheme.motherDark,
                PBMCTheme.motherDark.withOpacity(0.9),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.1),
                    radius: 20,
                    child: Text(
                      (request['motherName'] ?? 'M')
                          .toString()
                          .substring(0, 1)
                          .toUpperCase(),
                      style: TextStyle(
                        color: PBMCTheme.motherPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      request['motherName'] ?? 'Mother',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _statusPill(request['status']),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                goals,
                style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Iconsax.calendar,
                    size: 14,
                    color: PBMCTheme.textSecondary.withOpacity(0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    date,
                    style: TextStyle(
                      color: PBMCTheme.textSecondary.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  if (request['status'] == 'pending')
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Iconsax.close_circle,
                            color: PBMCTheme.errorColor,
                          ),
                          onPressed: () => _handleAction(request, 'reject'),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 20,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(
                            Iconsax.tick_circle,
                            color: PBMCTheme.successColor,
                          ),
                          onPressed: () => _handleAction(request, 'accept'),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 20,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(String status) {
    Color color;
    switch (status) {
      case 'completed':
        color = PBMCTheme.successColor;
        break;
      case 'rejected':
        color = PBMCTheme.errorColor;
        break;
      case 'in-progress':
        color = PBMCTheme.warningColor;
        break;
      default:
        color = PBMCTheme.motherTextSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Iconsax.note_remove, size: 48, color: PBMCTheme.motherTextSecondary),
        const SizedBox(height: 16),
        Text(
          'No requests yet',
          style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          'When mothers request plans, they\'ll appear here',
          style: TextStyle(color: PBMCTheme.textSecondary),
        ),
      ],
    ),
  );

  Widget _buildErrorState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Iconsax.warning_2, size: 48, color: PBMCTheme.errorColor),
        const SizedBox(height: 16),
        Text(
          'Failed to load requests',
          style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _loadRequests,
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
