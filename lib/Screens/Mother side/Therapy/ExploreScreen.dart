import 'package:flutter/material.dart';

class PsychiatristExploreScreen extends StatefulWidget {
  @override
  _PsychiatristExploreScreenState createState() => _PsychiatristExploreScreenState();
}

class _PsychiatristExploreScreenState extends State<PsychiatristExploreScreen> {
  List<Map<String, dynamic>> _psychiatrists = [
    {
      'id': '1',
      'name': 'Dr. Sarah Khan',
      'specialization': 'Postpartum Depression',
      'rating': 4.8,
      'fee': 2500,
      'nextAvailable': 'Tomorrow 10:00 AM'
    },
    // More doctors...
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Find Psychiatrists')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name or specialty',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _psychiatrists.length,
              itemBuilder: (context, index) {
                final doctor = _psychiatrists[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(doctor['name'][0])),
                    title: Text(doctor['name']),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doctor['specialization']),
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.amber, size: 16),
                            Text(doctor['rating'].toString()),
                            Spacer(),
                            Text('Rs. ${doctor['fee']}'),
                          ],
                        ),
                        Text('Next: ${doctor['nextAvailable']}'),
                      ],
                    ),
                    trailing: Icon(Icons.arrow_forward),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/psychiatrist-detail',
                        arguments: doctor,
                      );
                    },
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