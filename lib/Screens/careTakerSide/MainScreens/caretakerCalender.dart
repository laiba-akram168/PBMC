import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class CalendarScreen extends StatefulWidget {
  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final Color primaryColor = PBMCTheme.caretakerPrimary;
  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color accentColor = PBMCTheme.caretakerAccent;
  final Color cardColor = PBMCTheme.caretakerCardSoft;
  final Color textColor = const Color(0xFF1A3A2E);
  final Color textSecondary = const Color(0xFF4A5A54);

  // Service selection state
  final Map<String, bool> _selected = {};
  final Map<String, TextEditingController> _pricePerDayControllers = {};
  final Map<String, TextEditingController> _pricePerMonthControllers = {};

  final List<Map<String, dynamic>> babyCare = [
    {'label': 'Baby Feeding Support', 'price': 500},
    {'label': 'Baby Massage', 'price': 600},
    {'label': 'Bathing & Dressing (Newborn)', 'price': 700},
  ];
  final List<Map<String, dynamic>> motherCare = [
    {'label': 'Postnatal Care & Support', 'price': 800},
    {'label': 'Light Exercise / Mobility Help', 'price': 400},
    {'label': 'Meal Preparation for Mother', 'price': 500},
    {'label': 'Emotional & Companionship Support', 'price': 300},
  ];
  final List<Map<String, dynamic>> houseHelp = [
    {'label': 'Laundry & Ironing', 'price': 350},
    {'label': 'Dusting & Cleaning', 'price': 250},
    {'label': 'Kitchen Help', 'price': 300},
    {'label': 'Grocery Shopping', 'price': 200},
  ];

  @override
  void dispose() {
    for (var controller in _pricePerDayControllers.values) {
      controller.dispose();
    }
    for (var controller in _pricePerMonthControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text(
          "Add Service",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      backgroundColor: backgroundColor,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Baby Care'),
                  ...babyCare.map((item) => _serviceRow(item)).toList(),
                  SizedBox(height: 24),
                  _sectionTitle('Mother Care'),
                  ...motherCare.map((item) => _serviceRow(item)).toList(),
                  SizedBox(height: 24),
                  _sectionTitle('House Help'),
                  ...houseHelp.map((item) => _serviceRow(item)).toList(),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _saveSelectedServices,
                child: Text(
                  'Save',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _saveSelectedServices() async {
    final selectedServices = <Map<String, dynamic>>[];
    final allServices = [...babyCare, ...motherCare, ...houseHelp];

    // Check if any services are selected
    bool hasAnySelected = false;
    for (var item in allServices) {
      final label = (item['label'] ?? '').toString();
      if (_selected[label] == true) {
        hasAnySelected = true;
        final pricePerDayText = _pricePerDayControllers[label]?.text ?? '';
        final pricePerMonthText = _pricePerMonthControllers[label]?.text ?? '';

        if (pricePerDayText.isEmpty || pricePerMonthText.isEmpty) {
          // Service selected but prices not entered
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter both daily and monthly prices for "$label"'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        selectedServices.add({
          'label': label,
          'amountPerDay': pricePerDayText,
          'amountPerMonth': pricePerMonthText,
        });
      }
    }

    if (!hasAnySelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one service'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User not logged in.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      final uid = user.uid;
      final email = user.email ?? '';

      print(
        '📤 Saving ${selectedServices.length} services for uid=$uid, email=$email',
      );

      // Save all selected services in a single document (array) or as separate docs
      // Here, saving as separate docs for each service
      final batch = FirebaseFirestore.instance.batch();
      final servicesCollection = FirebaseFirestore.instance.collection(
        'services',
      );
      for (var service in selectedServices) {
        final docRef = servicesCollection.doc();
        final amountPerDay = double.tryParse(service['amountPerDay']) ?? 0.0;
        final amountPerMonth = double.tryParse(service['amountPerMonth']) ?? 0.0;

        final serviceData = {
          'serviceName': service['label'],
          'amountPerDay': amountPerDay,
          'amountPerMonth': amountPerMonth,
          'description': '',
          'caretakerUid': uid,
          'caretakerEmail': email,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        print(
          '   💾 Adding service: ${service['label']} - Day: $amountPerDay, Month: $amountPerMonth',
        );
        batch.set(docRef, serviceData);
      }
      await batch.commit();

      print('✅ All services saved successfully!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Services saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        for (var label in _selected.keys) {
          _selected[label] = false;
        }
        for (var controller in _pricePerDayControllers.values) {
          controller.clear();
        }
        for (var controller in _pricePerMonthControllers.values) {
          controller.clear();
        }
      });

      // Navigate back after successful save
      Navigator.pop(context);
    } catch (e) {
      print('❌ Error saving services: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving services: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: TextStyle(
          color: accentColor,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _serviceRow(Map<String, dynamic>? item) {
    if (item == null) {
      return SizedBox.shrink();
    }
    final label = (item['label'] ?? '')?.toString();
    if (label == null || label.isEmpty) {
      return SizedBox.shrink();
    }
    if (_pricePerDayControllers[label] == null) {
      _pricePerDayControllers[label] = TextEditingController(text: '');
    }
    if (_pricePerMonthControllers[label] == null) {
      _pricePerMonthControllers[label] = TextEditingController(text: '');
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: _selected[label] ?? false,
                onChanged: (val) {
                  setState(() {
                    _selected[label] = val ?? false;
                  });
                },
                activeColor: accentColor,
              ),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (_selected[label] == true) ...[
            SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Per Day',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 4),
                            TextField(
                              controller: _pricePerDayControllers[label],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                prefixText: 'PKR ',
                                hintText: '0',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: primaryColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: primaryColor, width: 2),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Per Month',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 4),
                            TextField(
                              controller: _pricePerMonthControllers[label],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                prefixText: 'PKR ',
                                hintText: '0',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: primaryColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: primaryColor, width: 2),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
