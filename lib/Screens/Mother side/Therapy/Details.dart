import 'package:flutter/material.dart';

class PsychiatristDetailScreen extends StatelessWidget {
  final Map<String, dynamic> psychiatrist;

  const PsychiatristDetailScreen({Key? key, required this.psychiatrist}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(psychiatrist['name']),
          bottom: TabBar(
            tabs: [
              Tab(text: 'About'),
              Tab(text: 'Reviews'),
              Tab(text: 'Availability'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAboutTab(),
            _buildReviewsTab(),
            _buildAvailabilityTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.pushNamed(
              context,
              '/book-request',
              arguments: psychiatrist,
            );
          },
          label: Text('Book Session'),
          icon: Icon(Icons.calendar_today),
        ),
      ),
    );
  }

  Widget _buildAboutTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Specialization: ${psychiatrist['specialization']}'),
          SizedBox(height: 16),
          Text('Experience: 8 years'),
          SizedBox(height: 16),
          Text('Fee: Rs. ${psychiatrist['fee']} per session'),
        ],
      ),
    );
  }

  Widget _buildReviewsTab() {
    return Center(child: Text('Reviews will appear here'));
  }

  Widget _buildAvailabilityTab() {
    return Center(child: Text('Available slots will appear here'));
  }
}