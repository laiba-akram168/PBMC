import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/prescription.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MethodScreen extends StatefulWidget {
  final String doctorId;
  final String motherId;
  final Map<String, dynamic> doctor;
  final Map<String, dynamic> bookingData;

  const MethodScreen({
    super.key,
    required this.doctorId,
    required this.motherId,
    required this.doctor,
    required this.bookingData,
  });

  @override
  State<MethodScreen> createState() => _MethodScreenState();
}

class _MethodScreenState extends State<MethodScreen> {
  String? _selectedMethod;
  Map<String, dynamic>? _selectedSlot;

  @override
  Widget build(BuildContext context) {
    final availability = widget.doctor['availability'] ?? [];

    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: Text(
          "Select Consultation",
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: PBMCTheme.textPrimary),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Consultation Method Section
            Text(
              "CONSULTATION METHOD",
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),

            // Method Cards
            _buildMethodCard("Video Call", "video", Icons.videocam_rounded),
            const SizedBox(height: 12),
            _buildMethodCard("Audio Call", "audio", Icons.phone_rounded),
            const SizedBox(height: 12),
            _buildMethodCard("Chat", "chat", Icons.chat_rounded),
            const SizedBox(height: 12),
            _buildMethodCard("In-Person", "in_person", Icons.person_rounded),

            const SizedBox(height: 24),

            // Time Slot Section (only shown for non-chat methods)
            if (_selectedMethod != "chat") ...[
              Text(
                "AVAILABLE TIME SLOTS",
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),

              if (availability.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PBMCTheme.cardColor.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: PBMCTheme.errorColor.withOpacity(0.3)),
                  ),
                  child: Center(
                    child: Text(
                      "No available slots at this time",
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                ...availability.map((slot) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildTimeSlotCard(slot),
                  );
                }),
            ],

            const Spacer(),

            // Continue Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_selectedMethod != null &&
                    (_selectedMethod == "chat" || _selectedSlot != null))
                    ? () async {
                  try {
                    final prefs = await SharedPreferences.getInstance();
                    final token = prefs.getString('token');

                    final response = await http.post(
                      Uri.parse('http://localhost:5000/api/therapy/book'),
                      headers: {
                        'Authorization': 'Bearer $token',
                        'Content-Type': 'application/json',
                      },
                      body: jsonEncode({
                        "doctorId": widget.doctorId,
                        "mode": _selectedMethod,
                        "selectedDay": _selectedSlot?['day'] ?? "Any",
                        "selectedTime": _selectedSlot != null
                            ? "${_selectedSlot!['startTime']} - ${_selectedSlot!['endTime']}"
                            : "Chat - Anytime",
                        "date": DateTime.now().toIso8601String(),
                        "timeSlot": _selectedSlot != null
                            ? "${_selectedSlot!['startTime']} - ${_selectedSlot!['endTime']}"
                            : "Any",
                        "paymentMethod": "Pending",
                      }),
                    );

                    if (response.statusCode == 201) {
                      final data = jsonDecode(response.body);
                      if (data['session'] == null || data['session'] is! Map<String, dynamic>) {
                        throw Exception("Invalid response from server: session is null or not a Map");
                      }
                      final Map<String, dynamic> session = Map<String, dynamic>.from(data['session']);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => UploadPrescriptionScreen(
                            bookingData: session, // ✅ contains _id
                            doctorId: widget.doctorId,
                            motherId: widget.motherId,
                            method: _selectedMethod!,
                            day: _selectedMethod == "chat"
                                ? "Any"
                                : _selectedSlot!['day'],
                            timeSlot: _selectedMethod == "chat"
                                ? "Chat - Anytime"
                                : "${_selectedSlot!['startTime']} - ${_selectedSlot!['endTime']}",
                            doctorFee: int.tryParse(widget.doctor['fee'].toString()) ?? 0,
                          ),
                        ),
                      );
                    } else {
                      throw Exception("Failed to book session: ${response.body}");
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text("Error: ${e.toString()}"),
                      backgroundColor: PBMCTheme.errorColor,
                    ));
                  }
                }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.primaryColor,
                  foregroundColor: PBMCTheme.accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  "CONTINUE",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodCard(String title, String value, IconData icon) {
    final isSelected = _selectedMethod == value;

    return Card(
      elevation: 0,
      color: isSelected
          ? PBMCTheme.primaryColor.withOpacity(0.2)
          : PBMCTheme.cardColor.withOpacity(0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? PBMCTheme.primaryColor : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _selectedMethod = value;
            if (value == "chat") {
              _selectedSlot = null;
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? PBMCTheme.primaryColor
                      : PBMCTheme.textSecondary.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? PBMCTheme.accentColor : PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (value == "in_person")
                      Text(
                        "At clinic location",
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Radio<String>(
                value: value,
                groupValue: _selectedMethod,
                onChanged: (val) {
                  setState(() {
                    _selectedMethod = val;
                    if (val == "chat") {
                      _selectedSlot = null;
                    }
                  });
                },
                activeColor: PBMCTheme.primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeSlotCard(Map<String, dynamic> slot) {
    final isSelected = _selectedSlot == slot;
    final display = "${slot['day']} • ${slot['startTime']} - ${slot['endTime']}";

    return Card(
      elevation: 0,
      color: isSelected
          ? PBMCTheme.primaryColor.withOpacity(0.2)
          : PBMCTheme.cardColor.withOpacity(0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? PBMCTheme.primaryColor : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedSlot = slot),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                color: isSelected ? PBMCTheme.primaryColor : PBMCTheme.textSecondary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  display,
                  style: TextStyle(
                    color: PBMCTheme.textPrimary,
                    fontSize: 15,
                  ),
                ),
              ),
              Radio<Map<String, dynamic>>(
                value: slot,
                groupValue: _selectedSlot,
                onChanged: (val) => setState(() => _selectedSlot = val),
                activeColor: PBMCTheme.primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}