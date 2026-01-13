import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class JobLocationScreen extends StatelessWidget {
  final Color primaryColor = PBMCTheme.caretakerPrimary;
  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color accentColor = PBMCTheme.caretakerAccent;
  final Color cardColor = PBMCTheme.caretakerCardSoft;
  final Color textColor = const Color(0xFF1A3A2E);
  final Color textSecondary = const Color(0xFF4A5A54);
  final Color headerColor = PBMCTheme.caretakerPrimary;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double padding = screenWidth * 0.05;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          'Job Location Detail',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: headerColor,
        elevation: 4,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
              children: [
                SizedBox(height: constraints.maxHeight * 0.03),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.red, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Destination',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: backgroundColor,
                                fontSize: screenWidth * 0.04,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.my_location, color: Colors.grey[700], size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Current Location',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: screenWidth * 0.04,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                          '🚍 Route: 5.3 km | 14 min',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: screenWidth * 0.042,
                            color: backgroundColor,
                          ),
                        ),
                        SizedBox(height: 16),
                        Row(
                          children: [
                            _transportButton('🚶 Walk'),
                            _transportButton('🚗 Drive'),
                            _transportButton('🚌 Public'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: constraints.maxHeight * 0.03),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Client: Sara Ahmed',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: screenWidth * 0.045,
                            color: backgroundColor,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '112-B, Model Town, Lahore',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: screenWidth * 0.04,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Start: 10:00 AM | Duration: 4 hrs',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: screenWidth * 0.04,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Spacer(),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding, vertical: 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigation logic
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Start Navigation',
                        style: TextStyle(
                          fontSize: screenWidth * 0.045,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _transportButton(String label) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 4),
        padding: EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: primaryColor,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
