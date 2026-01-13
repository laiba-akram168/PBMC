import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class ProfileAvailabilityScreen extends StatefulWidget {
  @override
  _ProfileAvailabilityScreenState createState() =>
      _ProfileAvailabilityScreenState();
}

class _ProfileAvailabilityScreenState extends State<ProfileAvailabilityScreen> {
  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color headerColor = PBMCTheme.caretakerPrimary;
  final Color inputColor = PBMCTheme.caretakerPrimary;
  final Color textColor = const Color(0xFF1A3A2E);
  final Color textSecondary = const Color(0xFF4A5A54);
  final Color cardColor = PBMCTheme.caretakerCardSoft;

  final List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final Set<String> selectedDays = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
           'Profile & Availability',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: headerColor,
        elevation: 4,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 10),

              _buildInputField('Full Name', 'Enter full name'),
              _buildInputField('Email', 'Enter email'),
              _buildInputField('Phone', 'Enter phone'),
              _buildInputField(
                  'Years of Experience', 'Enter years of experience'),

              SizedBox(height: 20),
              Text('Available Days',
                  style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: days.map((day) {
                  final isSelected = selectedDays.contains(day);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          selectedDays.remove(day);
                        } else {
                          selectedDays.add(day);
                        }
                      });
                    },
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: textColor),
                        borderRadius: BorderRadius.circular(30),
                        color: isSelected ? PBMCTheme.caretakerPrimary.withOpacity(0.2) : Colors.transparent,
                      ),
                      child: Text(
                        day,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              SizedBox(height: 20),
              Text('Time Slots',
                  style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 10),

              _timeSlotBox('Morning'),
              _timeSlotBox('Afternoon'),
              _timeSlotBox('Evening'),

              SizedBox(height: 30),
              Center(
                child: ElevatedButton(
                  onPressed: () {
                    // Handle save
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: headerColor,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text('Update Profile',
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        TextField(
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white70),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: PBMCTheme.caretakerSecondary),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: PBMCTheme.caretakerSecondary),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: PBMCTheme.caretakerPrimary, width: 2),
            ),
          ),
          style: TextStyle(color: Colors.black87),
        ),
      ]),
    );
  }

  Widget _timeSlotBox(String label) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.symmetric(horizontal: 12),
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PBMCTheme.caretakerSecondary),
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: TextStyle(color: textColor, fontSize: 16),
      ),
    );
  }
}
