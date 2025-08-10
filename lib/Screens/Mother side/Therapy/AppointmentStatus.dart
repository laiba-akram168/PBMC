import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppointmentStatusScreen extends StatefulWidget {
  @override
  _AppointmentStatusScreenState createState() => _AppointmentStatusScreenState();
}

class _AppointmentStatusScreenState extends State<AppointmentStatusScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Load requests from backend
    _requests = [
      {
        'id': '1',
        'doctor': 'Dr. Sarah Khan',
        'date': DateTime.now().add(Duration(days: 1)),
        'mode': 'Video Call',
        'status': 'approved',
        'isPaid': false,
      },
      // More requests...
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Therapy Requests'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRequestList('pending'),
          _buildRequestList('approved'),
          _buildRequestList('completed'),
          _buildRequestList('cancelled'),
        ],
      ),
    );
  }

  Widget _buildRequestList(String status) {
    final filteredRequests = _requests.where((r) => r['status'] == status).toList();

    if (filteredRequests.isEmpty) {
      return Center(child: Text('No $status requests'));
    }

    return ListView.builder(
      itemCount: filteredRequests.length,
      itemBuilder: (context, index) {
        final request = filteredRequests[index];
        return Card(
          child: ListTile(
            title: Text(request['doctor']),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat.yMMMd().format(request['date'])),
                Text(request['mode']),
                Chip(
                  label: Text(request['status'].toUpperCase()),
                  backgroundColor: _getStatusColor(request['status']),
                ),
                if (request['status'] == 'approved' && !request['isPaid'])
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/payment',
                      arguments: request,
                    ),
                    child: Text('Pay Now'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved': return Colors.green.shade100;
      case 'pending': return Colors.amber.shade100;
      case 'cancelled': return Colors.red.shade100;
      default: return Colors.grey.shade100;
    }
  }
}