import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';

class SessionHistoryScreen extends StatefulWidget {
  const SessionHistoryScreen({super.key});

  @override
  State<SessionHistoryScreen> createState() => _SessionHistoryScreenState();
}

class _SessionHistoryScreenState extends State<SessionHistoryScreen> {
  final List<TherapySession> _sessions = [
    TherapySession(
      id: '1',
      motherName: 'Ayesha Khan',
      date: DateTime.now().subtract(const Duration(days: 1)),
      duration: 45,
      mode: 'Video Call',
      method: 'CBT',
      prescriptionUrl: 'https://example.com/prescription1.pdf',
      feedback: 'Very helpful session, doctor was very understanding',
    ),
    // More sample data...
  ];

  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final filteredSessions = _filter == 'all'
        ? _sessions
        : _sessions.where((s) => s.mode.toLowerCase() == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: _showFilterOptions,
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search sessions...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (query) {
                // Implement search functionality
              },
            ),
          ),
          Expanded(
            child: filteredSessions.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 48,
                    color: PBMCTheme.textSecondary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No sessions found',
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredSessions.length,
              itemBuilder: (context, index) {
                final session = filteredSessions[index];
                return _buildSessionCard(session);
              },
            ),
          ),
        ],
      ),
    )
    );
  }

  Widget _buildSessionCard(TherapySession session) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('hh:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showSessionDetails(session),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    session.motherName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: PBMCTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      session.mode,
                      style: TextStyle(
                        color: PBMCTheme.primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${dateFormat.format(session.date)} • ${timeFormat.format(session.date)}',
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.timer,
                    size: 16,
                    color: PBMCTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${session.duration} mins',
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.psychology,
                    size: 16,
                    color: PBMCTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    session.method,
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              if (session.feedback != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Feedback: "${session.feedback!}"',
                  style: TextStyle(
                    color: PBMCTheme.textPrimary,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _viewPrescription(session),
                  child: const Text('View Prescription'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
              const Text(
                'Filter Sessions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip('All', 'all'),
                  _buildFilterChip('Video Call', 'video call'),
                  _buildFilterChip('In-Person', 'in-person'),
                  _buildFilterChip('Chat', 'chat'),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (selected) {
        setState(() => _filter = value);
        Navigator.pop(context);
      },
      selectedColor: PBMCTheme.primaryColor,
      labelStyle: TextStyle(
        color: _filter == value ? Colors.white : PBMCTheme.textPrimary,
      ),
    );
  }

  void _showSessionDetails(TherapySession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Session Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Mother', session.motherName),
              _buildDetailRow('Date', DateFormat.yMMMd().format(session.date)),
              _buildDetailRow('Time', DateFormat.jm().format(session.date)),
              _buildDetailRow('Duration', '${session.duration} minutes'),
              _buildDetailRow('Mode', session.mode),
              _buildDetailRow('Method', session.method),
              if (session.feedback != null)
                _buildDetailRow('Feedback', session.feedback!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              _viewPrescription(session);
              Navigator.pop(context);
            },
            child: const Text('View Prescription'),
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
            width: 80,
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

  void _viewPrescription(TherapySession session) {
    if (session.prescriptionUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('No prescription available for this session'),
          backgroundColor: PBMCTheme.warningColor,
        ),
      );
      return;
    }

    // Implement prescription viewing logic
    // This could open a PDF viewer or image viewer
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Prescription for ${session.motherName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf,
              size: 48,
              color: PBMCTheme.primaryColor,
            ),
            const SizedBox(height: 16),
            Text('Prescription PDF'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              // Implement download functionality
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }
}

class TherapySession {
  final String id;
  final String motherName;
  final DateTime date;
  final int duration;
  final String mode;
  final String method;
  final String? prescriptionUrl;
  final String? feedback;

  TherapySession({
    required this.id,
    required this.motherName,
    required this.date,
    required this.duration,
    required this.mode,
    required this.method,
    this.prescriptionUrl,
    this.feedback,
  });
}