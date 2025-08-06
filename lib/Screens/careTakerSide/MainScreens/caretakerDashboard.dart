import 'package:flutter/material.dart';
import '../Authentications/caretakerProfile.dart';
import 'caretakerCalender.dart';
import 'caretakerChat.dart';
import 'caretakerEarningsSummary.dart';
import 'caretakerRequest.dart';

class CaretakerDashboard extends StatelessWidget {
  final Color primaryColor = const Color(0xFF6F5792);
  final Color backgroundColor = const Color(0xFF452B53);
  final Color accentColor = const Color(0xFFA67DC8);
  final Color cardColor = Colors.white;
  final Color textColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Welcome Back!',
                        style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => CaretakerProfileScreen(userId: '', email: '',)),
                          );
                        },
                        child: CircleAvatar(
                          backgroundColor: accentColor,
                          radius: 24,
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 28),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Overview Heading
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Today's Overview",
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // Horizontal Stats
                SizedBox(
                  height: 120,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    padding: const EdgeInsets.only(right: 20),
                    children: [
                      _statCard(
                          "Jobs Today", "5", Icons.work, context, screenWidth),
                      _statCard("New Messages", "3", Icons.message, context,
                          screenWidth),
                      _statCard(
                          "Rating", "4.7", Icons.star, context, screenWidth),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Quick Access Heading
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Quick Access",
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // Grid Access Menu
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    childAspectRatio: 1.3,
                    children: [
                      _menuCard("Calendar", Icons.calendar_month, () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CalendarScreen()));
                      }),
                      _menuCard("Job Requests", Icons.assignment, () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CaretakerRequestsScreen()));
                      }),
                      _menuCard("Accepted Jobs", Icons.check_circle, () {
                        // TODO: Add navigation
                      }),
                      _menuCard("Chat", Icons.chat_bubble, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => ChatScreen()));
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Recent Activity Heading
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Recent Activity",
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // Recent Activity Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.notifications, color: primaryColor),
                            const SizedBox(width: 8),
                            Text(
                              "New Job Match!",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "A new job matched your profile. Check it out!",
                          style: TextStyle(fontSize: 15),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "10 minutes ago",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Stat Card
  Widget _statCard(String title, String value, IconData icon,
      BuildContext context, double width) {
    return GestureDetector(
      onTap: () {
        if (title == "New Messages") {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => ChatScreen()));
        } else if (title == "Jobs Today") {
          Navigator.push(context,
              MaterialPageRoute(builder: (context) => EarningsSummaryScreen()));
        }
      },
      child: Container(
        width: width * 0.4,
        margin: const EdgeInsets.only(left: 15),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accentColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Menu Card
  Widget _menuCard(String title, IconData icon, Function onTap) {
    return GestureDetector(
      onTap: () => onTap(),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: primaryColor, size: 32),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
