import 'package:flutter/material.dart';

class BookTherapyRequestScreen extends StatefulWidget {
  final Map<String, dynamic> psychiatrist;

  const BookTherapyRequestScreen({Key? key, required this.psychiatrist}) : super(key: key);

  @override
  _BookTherapyRequestScreenState createState() => _BookTherapyRequestScreenState();
}

class _BookTherapyRequestScreenState extends State<BookTherapyRequestScreen> {
  String _selectedMode = 'Video Call';
  DateTime? _selectedDate;
  String _reason = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Request Therapy Session')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dr. ${widget.psychiatrist['name']}', style: TextStyle(fontSize: 20)),
            SizedBox(height: 20),

            DropdownButtonFormField<String>(
              value: _selectedMode,
              items: ['Video Call', 'Voice Call', 'In-Person']
                  .map((mode) => DropdownMenuItem(value: mode, child: Text(mode)))
                  .toList(),
              onChanged: (value) => setState(() => _selectedMode = value!),
              decoration: InputDecoration(labelText: 'Session Mode'),
            ),

            SizedBox(height: 16),
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(Duration(days: 30)),
                );
                setState(() => _selectedDate = date);
              },
              child: InputDecorator(
                decoration: InputDecoration(labelText: 'Preferred Date'),
                child: Text(_selectedDate != null
                    ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                    : 'Select date'),
              ),
            ),

            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Reason for Therapy',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: (value) => _reason = value,
            ),

            SizedBox(height: 16),
            Row(
              children: [
                Checkbox(value: true, onChanged: (val) {}),
                Text('I agree to privacy policy'),
              ],
            ),

            Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  if (_selectedDate == null || _reason.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Please fill all fields')),
                    );
                    return;
                  }

                  Navigator.pushNamed(
                    context,
                    '/appointment-status',
                    arguments: {
                      'psychiatrist': widget.psychiatrist,
                      'mode': _selectedMode,
                      'date': _selectedDate,
                      'status': 'pending',
                    },
                  );
                },
                child: Text('Submit Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}