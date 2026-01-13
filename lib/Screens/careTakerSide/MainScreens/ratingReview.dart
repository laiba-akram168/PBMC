import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class RatingsReviewsScreen extends StatelessWidget {
  final Color backgroundColor = PBMCTheme.caretakerLight;
  final Color headerColor = PBMCTheme.caretakerPrimary;
  final Color cardColor = PBMCTheme.caretakerCardSoft;
  final Color textColor = const Color(0xFF1A3A2E);
  final Color textSecondary = const Color(0xFF4A5A54);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.symmetric(vertical: 20),
              width: double.infinity,
              color: headerColor,
              child: Center(
                child: Text(
                  'Ratings & Reviews',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Scrollable content
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  // Average Rating
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: PBMCTheme.caretakerSecondary),
                    ),
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Text('⭐ 4.7 / 5.0',
                            style: TextStyle(
                                color: PBMCTheme.caretakerTextPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        Spacer(),
                        Text('Based on 36 reviews',
                            style: TextStyle(color: PBMCTheme.caretakerTextSecondary)),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),

                  // Sara Ahmed Review
                  _buildReviewCard(
                    name: 'Sara Ahmed',
                    stars: 5,
                    comment:
                        'Amazing caretaker, punctual and polite.',
                  ),

                  // Fatima Noor Review
                  _buildReviewCard(
                    name: 'Fatima Noor',
                    stars: 3,
                    comment:
                        'Very helpful, just wish timing was more flexible.',
                  ),

                  SizedBox(height: 20),

                  // Awaiting Ratings Label
                  Row(
                    children: [
                      Icon(Icons.radio_button_checked,
                          size: 18, color: PBMCTheme.caretakerTextSecondary),
                      SizedBox(width: 8),
                      Text('Awaiting Ratings',
                          style: TextStyle(
                              color: PBMCTheme.caretakerTextPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                  SizedBox(height: 12),

                  // Mother 1 Pending
                  _buildPendingCard('Mother 1', 'Job completed on May 2'),

                  // Mother 2 Pending
                  _buildPendingCard('Mother 2', 'Job completed on May 2'),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard({String name = '', int stars = 5, String comment = ''}) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$name ${'⭐' * stars}',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 6),
          Text(comment, style: TextStyle(color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildPendingCard(String name, String subtitle) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(fontSize: 14, color: Colors.black54)),
        ],
      ),
    );
  }
}