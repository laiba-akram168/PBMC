import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';

class TherapyRequestsScreen extends StatefulWidget {
  const TherapyRequestsScreen({super.key});

  @override
  State<TherapyRequestsScreen> createState() => _TherapyRequestsScreenState();
}

class _TherapyRequestsScreenState extends State<TherapyRequestsScreen> {
  final List<TherapyRequest> _requests = [
    TherapyRequest(
      id: '1',
      motherName: 'Ayesha Khan',
      time: DateTime.now().subtract(const Duration(hours: 2)),
      mode: 'Video Call',
      method: 'Cognitive Behavioral Therapy',
      reason: 'Experiencing anxiety and panic attacks for the past 3 months. Need professional help to manage symptoms.',
      status: 'pending',
    ),
    TherapyRequest(
      id: '2',
      motherName: 'Fatima Ahmed',
      time: DateTime.now().subtract(const Duration(days: 1)),
      mode: 'In-Person',
      method: 'Psychodynamic Therapy',
      reason: 'Postpartum depression symptoms persisting beyond 6 months after delivery.',
      status: 'pending',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Therapy Requests', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: _showFilterOptions,
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: _requests.isEmpty
              ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.request_page,
              size: 48,
              color: PBMCTheme.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No therapy requests',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _refreshRequests,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _requests.length,
          itemBuilder: (context, index) {
            final request = _requests[index];
            return _buildRequestCard(request);
          },
        ),
      ),
    )
    );
  }

  Widget _buildRequestCard(TherapyRequest request) {
    final timeFormat = DateFormat('MMM dd, hh:mm a');
    final statusColor = _getStatusColor(request.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showDetails(request),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    request.motherName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      request.status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                timeFormat.format(request.time),
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    request.mode == 'Video Call' ? Icons.videocam : Icons.person,
                    size: 16,
                    color: PBMCTheme.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    request.mode,
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.psychology,
                    size: 16,
                    color: PBMCTheme.accentColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    request.method,
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (request.status == 'pending')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _rejectRequest(request.id),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: PBMCTheme.errorColor),
                        ),
                        child: Text(
                          'Reject',
                          style: TextStyle(color: PBMCTheme.errorColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _approveRequest(request.id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.successColor,
                        ),
                        child: const Text('Approve'),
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

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return PBMCTheme.successColor;
      case 'rejected':
        return PBMCTheme.errorColor;
      case 'pending':
        return PBMCTheme.warningColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  Future<void> _refreshRequests() async {
    // Implement refresh logic
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Filter Requests'),
              // Add filter options here
            ],
          ),
        );
      },
    );
  }

  void _showDetails(TherapyRequest request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Mother', request.motherName),
              _buildDetailRow('Requested On', DateFormat.yMMMd().add_jm().format(request.time)),
              _buildDetailRow('Therapy Method', request.method),
              _buildDetailRow('Session Mode', request.mode),
              const SizedBox(height: 16),
              Text(
                'Reason for Therapy:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                request.reason,
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (request.status == 'pending')
            ElevatedButton(
              onPressed: () {
                _approveRequest(request.id);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.successColor,
              ),
              child: const Text('Approve'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  void _approveRequest(String id) {
    setState(() {
      _requests.firstWhere((r) => r.id == id).status = 'approved';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Request approved successfully'),
        backgroundColor: PBMCTheme.successColor,
      ),
    );
    // Implement backend approval logic
  }

  void _rejectRequest(String id) {
    setState(() {
      _requests.firstWhere((r) => r.id == id).status = 'rejected';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Request rejected'),
        backgroundColor: PBMCTheme.errorColor,
      ),
    );
    // Implement backend rejection logic
  }
}

class TherapyRequest {
  String id;
  String motherName;
  DateTime time;
  String mode;
  String method;
  String reason;
  String status;

  TherapyRequest({
    required this.id,
    required this.motherName,
    required this.time,
    required this.mode,
    required this.method,
    required this.reason,
    required this.status,
  });
}