import 'package:flutter/material.dart';

class CaretakerRequestsScreen extends StatelessWidget {
  final List<Map<String, String>> requests = [
    {'motherName': 'Mrs. Ayesha Khan', 'location': 'Model Town, Lahore', 'time': '10:00 AM - 2:00 PM', 'price': 'Rs. 1500'},
    {'motherName': 'Mrs. Saba Ali', 'location': 'DHA Phase 5, Lahore', 'time': '2:00 PM - 6:00 PM', 'price': 'Rs. 1800'},
    {'motherName': 'Mrs. Zara Sheikh', 'location': 'Gulberg, Lahore', 'time': '9:00 AM - 1:00 PM', 'price': 'Rs. 1600'},
    {'motherName': 'Mrs. Hina Saeed', 'location': 'Johar Town, Lahore', 'time': '3:00 PM - 7:00 PM', 'price': 'Rs. 1700'},
    {'motherName': 'Mrs. Amna Babar', 'location': 'Shalimar Town, Lahore', 'time': '8:00 AM - 12:00 PM', 'price': 'Rs. 1400'},
    {'motherName': 'Mrs. Nida Kamal', 'location': 'Faisal Town, Lahore', 'time': '1:00 PM - 5:00 PM', 'price': 'Rs. 1750'},
    {'motherName': 'Mrs. Fariha Imran', 'location': 'Township, Lahore', 'time': '11:00 AM - 3:00 PM', 'price': 'Rs. 1550'},
    {'motherName': 'Mrs. Bushra Adeel', 'location': 'Sabzazar, Lahore', 'time': '4:00 PM - 8:00 PM', 'price': 'Rs. 1650'},
    {'motherName': 'Mrs. Samra Qureshi', 'location': 'Cantt, Lahore', 'time': '7:00 AM - 11:00 AM', 'price': 'Rs. 1500'},
    {'motherName': 'Mrs. Sana Mirza', 'location': 'Askari, Lahore', 'time': '12:00 PM - 4:00 PM', 'price': 'Rs. 1600'},
  ];

  final Color primaryColor = const Color(0xFF6F5792);
  final Color backgroundColor = const Color(0xFF452B53);
  final Color accentColor = const Color(0xFFA67DC8);
  final Color cardColor = Colors.white;
  final Color textColor = Colors.white;
  final Color headerColor = const Color(0xFF6F5792);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = screenWidth / 375; // base width for scaling

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          'Job Requests',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18 * scaleFactor,
          ),
        ),
        backgroundColor: headerColor,
        centerTitle: true,
        elevation: 4,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: EdgeInsets.only(top: 10 * scaleFactor),
        child: ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 15 * scaleFactor,
                vertical: 10 * scaleFactor,
              ),
              child: Card(
                color: cardColor,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16 * scaleFactor),
                ),
                child: Padding(
                  padding: EdgeInsets.all(12 * scaleFactor),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person_pin_circle, color: accentColor, size: 24 * scaleFactor),
                          SizedBox(width: 8 * scaleFactor),
                          Expanded(
                            child: Text(
                              request['motherName'] ?? '',
                              style: TextStyle(
                                fontSize: 17 * scaleFactor,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10 * scaleFactor),
                      Text(
                        '📍 ${request['location']}',
                        style: TextStyle(fontSize: 15 * scaleFactor, color: Colors.black87),
                      ),
                      Text(
                        '⏰ ${request['time']}',
                        style: TextStyle(fontSize: 15 * scaleFactor, color: Colors.black87),
                      ),
                      Text(
                        '💸 ${request['price']}',
                        style: TextStyle(fontSize: 15 * scaleFactor, color: Colors.black87),
                      ),
                      SizedBox(height: 15 * scaleFactor),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Request Accepted'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.green,
                                side: const BorderSide(color: Colors.green),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14 * scaleFactor,
                                  vertical: 8 * scaleFactor,
                                ),
                              ),
                              icon: Icon(Icons.check, size: 20 * scaleFactor),
                              label: Text('Accept', style: TextStyle(fontSize: 14 * scaleFactor)),
                            ),
                          ),
                          SizedBox(width: 10 * scaleFactor),
                          Flexible(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Request Declined'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14 * scaleFactor,
                                  vertical: 8 * scaleFactor,
                                ),
                              ),
                              icon: Icon(Icons.close, size: 20 * scaleFactor),
                              label: Text('Decline', style: TextStyle(fontSize: 14 * scaleFactor)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
