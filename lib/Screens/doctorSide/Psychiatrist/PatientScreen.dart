import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';

class PatientProfileScreen extends StatelessWidget {
  final String patientId;

  const PatientProfileScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    // Sample data - replace with actual data from your backend
    final patientData = {
      'name': 'Ayesha Khan',
      'age': 32,
      'contact': '+923001234567',
      'email': 'ayesha.khan@example.com',
      'address': 'House 123, Street 45, Islamabad',
      'medicalHistory': 'Postpartum depression, Anxiety disorder',
      'sessionsCompleted': 6,
    };

    final sessions = [
      {
        'date': DateTime.now().subtract(const Duration(days: 15)),
        'duration': 45,
        'mode': 'Video Call',
        'method': 'CBT',
      },
      // More sample sessions...
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Profile', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
      ),
        body: PBMCTheme.buildBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientHeader(patientData),
            const SizedBox(height: 24),
            _buildSectionTitle('Personal Information'),
            _buildInfoCard(patientData),
            const SizedBox(height: 24),
            _buildSectionTitle('Medical History'),
            // _buildMedicalHistory(patientData['medicalHistory']),
            const SizedBox(height: 24),
            _buildSectionTitle('Previous Sessions'),
            _buildSessionList(sessions),
          ],
        ),
      ),
    )
    );
  }

  Widget _buildPatientHeader(Map<String, dynamic> data) {
    return Row(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: PBMCTheme.primaryColor.withOpacity(0.1),
          child: Text(
            data['name'][0],
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: PBMCTheme.primaryColor,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['name'],
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            Text(
              '${data['age']} years old',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
              ),
            ),
            Text(
              '${data['sessionsCompleted']} sessions completed',
              style: TextStyle(
                color: PBMCTheme.primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: PBMCTheme.textPrimary,
      ),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> data) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: PBMCTheme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInfoRow('Contact', data['contact']),
            _buildInfoRow('Email', data['email']),
            _buildInfoRow('Address', data['address']),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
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

  Widget _buildMedicalHistory(String? history) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: PBMCTheme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          history ?? 'No medical history recorded',
          style: TextStyle(color: PBMCTheme.textSecondary),
        ),
      ),
    );
  }

  Widget _buildSessionList(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: PBMCTheme.cardColor,
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No previous sessions found'),
        ),
      );
    }

    return Column(
      children: sessions.map((session) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: PBMCTheme.cardColor,
          child: ListTile(
            leading: Icon(
              session['mode'] == 'Video Call' ? Icons.videocam : Icons.person,
              color: PBMCTheme.primaryColor,
            ),
            title: Text(
              DateFormat.yMMMd().format(session['date']),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            subtitle: Text(
              '${session['duration']} mins • ${session['method']}',
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Show session details
            },
          ),
        );
      }).toList(),
    );
  }
}