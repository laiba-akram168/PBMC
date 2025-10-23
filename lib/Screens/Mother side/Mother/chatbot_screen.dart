// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:google_generative_ai/google_generative_ai.dart';
// import 'package:flutter_ai_toolkit/flutter_ai_toolkit.dart';

// class PpdChatScreen extends StatefulWidget {
//   const PpdChatScreen({super.key});

//   @override
//   State<PpdChatScreen> createState() => _PpdChatScreenState();
// }

// class _PpdChatScreenState extends State<PpdChatScreen> 
//     with SingleTickerProviderStateMixin {
//   String apiKey = "AIzaSyAN010v4lSqefXpFA7ofWxtVoD58Nm7CTw";

//   // Animation controllers
//   late AnimationController _animationController;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _scaleAnimation;

//   // Theme colors
//   final Color _primaryColor = Color(0xFF9C27B0);
//   final Color _secondaryColor = Color(0xFFE1BEE7);
//   final Color _accentColor = Color(0xFFF8BBD0);
//   final Color _backgroundColor = Color(0xFFFCE4EC);
//   final Color _cardColor = Colors.white;
//   final Color _textColor = Color(0xFF4A4A4A);

//   @override
//   void initState() {
//     super.initState();
    
//     _animationController = AnimationController(
//       vsync: this,
//       duration: Duration(milliseconds: 1000),
//     );

//     _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(
//         parent: _animationController,
//         curve: Curves.easeInOut,
//       ),
//     );

//     _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
//       CurvedAnimation(
//         parent: _animationController,
//         curve: Curves.elasticOut,
//       ),
//     );

//     // Start animations
//     Future.delayed(Duration(milliseconds: 300), () {
//       _animationController.forward();
//     });
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }

  

//   Widget _buildWelcomeMessage() {
//     return ScaleTransition(
//       scale: _scaleAnimation,
//       child: FadeTransition(
//         opacity: _fadeAnimation,
//         child: Container(
//           margin: EdgeInsets.all(16),
//           padding: EdgeInsets.all(20),
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 _primaryColor.withOpacity(0.05),
//                 _accentColor.withOpacity(0.05),
//               ],
//             ),
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(
//               color: _primaryColor.withOpacity(0.1),
//               width: 1,
//             ),
//           ),
//           child: Column(
//             children: [
//               Row(
//                 children: [
//                   Container(
//                     padding: EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: _primaryColor.withOpacity(0.1),
//                       shape: BoxShape.circle,
//                     ),
//                     child: Icon(
//                       Icons.health_and_safety,
//                       color: _primaryColor,
//                       size: 24,
//                     ),
//                   ),
//                   SizedBox(width: 12),
//                   Expanded(
//                     child: Text(
//                       "PPD Support Assistant",
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: _primaryColor,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               SizedBox(height: 16),
//               Text(
//                 "Hello 🌸 I'm here to support you through Postpartum Depression (PPD). "
//                 "You can share how you feel, and I'll help with kind advice and guidance.",
//                 style: TextStyle(
//                   fontSize: 16,
//                   color: _textColor,
//                   height: 1.5,
//                 ),
//                 textAlign: TextAlign.center,
//               ),
//               SizedBox(height: 16),
//               Wrap(
//                 spacing: 8,
//                 runSpacing: 8,
//                 children: [
//                   Chip(
//                     label: Text('Confidential'),
//                     backgroundColor: _secondaryColor.withOpacity(0.2),
//                     labelStyle: TextStyle(color: _primaryColor),
//                   ),
//                   Chip(
//                     label: Text('Supportive'),
//                     backgroundColor: _accentColor.withOpacity(0.2),
//                     labelStyle: TextStyle(color: _primaryColor),
//                   ),
//                   Chip(
//                     label: Text('Professional'),
//                     backgroundColor: _primaryColor.withOpacity(0.1),
//                     labelStyle: TextStyle(color: _primaryColor),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _backgroundColor,
//       body: AnimatedContainer(
//         duration: Duration(milliseconds: 500),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               _backgroundColor,
//               _backgroundColor.withOpacity(0.9),
//             ],
//           ),
//         ),
//         child: SafeArea(
//           child: Column(
//             children: [
//               // Custom App Bar
//               Material(
//                 elevation: 2,
//                 color: _cardColor,
//                 child: Container(
//                   padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//                   decoration: BoxDecoration(
//                     color: _cardColor,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.1),
//                         blurRadius: 8,
//                         offset: Offset(0, 2),
//                       ),
//                     ],
//                   ),
//                   child: Row(
//                     children: [
//                       GestureDetector(
//                         onTap: () => Navigator.pop(context),
//                         child: Container(
//                           padding: EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: _primaryColor.withOpacity(0.1),
//                             shape: BoxShape.circle,
//                           ),
//                           child: Icon(
//                             Icons.arrow_back_ios_new_rounded,
//                             size: 20,
//                             color: _primaryColor,
//                           ),
//                         ),
//                       ),
//                       SizedBox(width: 12),
//                       Container(
//                         padding: EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           gradient: LinearGradient(
//                             colors: [_primaryColor, _primaryColor.withOpacity(0.8)],
//                           ),
//                           shape: BoxShape.circle,
//                         ),
//                         child: Icon(
//                           Icons.psychology_alt_outlined,
//                           color: Colors.white,
//                           size: 20,
//                         ),
//                       ),
//                       SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "PPD Support Chat",
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold,
//                                 color: _textColor,
//                               ),
//                             ),
//                             Text(
//                               "Always here to listen 💕",
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: _textColor.withOpacity(0.6),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       Container(
//                         padding: EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: _accentColor.withOpacity(0.2),
//                           shape: BoxShape.circle,
//                         ),
//                         child: Icon(
//                           Icons.medical_services_outlined,
//                           size: 20,
//                           color: _primaryColor,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),

//               Expanded(
//                 child: LlmChatView(
//                   suggestions: const [
//                     "I'm feeling sad and anxious after giving birth.",
//                     "How can I manage my mood swings?",
//                     "What should I do if I feel disconnected from my baby?",
//                     "Can postpartum depression go away on its own?",
//                     "When should I talk to a doctor about my feelings?",
//                     "I'm having trouble sleeping since delivery.",
//                     "How can I ask for help from family members?",
//                     "What are some self-care tips for new moms?",
//                   ],
//                   style: LlmChatViewStyle(
//                     backgroundColor: Colors.transparent,
//                     chatInputStyle: ChatInputStyle(
//                       hintText: "Share your feelings or ask a question...",
//                       hintStyle: TextStyle(
//                         color: _textColor.withOpacity(0.6),
//                         fontSize: 16,
//                       ),
//                       textStyle: TextStyle(
//                         color: _textColor,
//                         fontSize: 16,
//                       ),
//                       decoration: BoxDecoration(
//                         color: _cardColor,
//                         borderRadius: BorderRadius.circular(25),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withOpacity(0.1),
//                             blurRadius: 10,
//                             offset: Offset(0, 2),
//                           ),
//                         ],
//                         border: Border.all(
//                           color: _primaryColor.withOpacity(0.1),
//                           width: 1,
//                         ),
//                       ),
//                     ),
//                   ),
//                   provider: GeminiProvider(
//                     model: GenerativeModel(
//                       model: "gemini-2.0-flash",
//                       apiKey: apiKey,
//                       systemInstruction: Content.system(
//                         "You are a compassionate and supportive assistant specialized in helping mothers with Postpartum Depression (PPD). "
//                         "Provide emotional support, coping strategies, lifestyle tips, and general guidance on PPD. "
//                         "Always respond with empathy, warmth, and understanding. "
//                         "Use gentle, encouraging language and include supportive emojis when appropriate. "
//                         "Focus on practical advice while being emotionally supportive. "
//                         "Encourage seeking help from healthcare professionals when needed. "
//                         "Keep responses conversational but informative. "
//                         "If a question is unrelated to postpartum depression, gently remind the user that your focus is on postpartum mental health."
//                         "Important: Always prioritize emotional safety and never provide medical diagnoses."
//                       ),
//                     ),
//                   ),
//                   welcomeMessage: "",
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//       // Floating Action Button for Emergency Help
//       floatingActionButton: ScaleTransition(
//         scale: _scaleAnimation,
//         child: FloatingActionButton.extended(
//           onPressed: () {
//             _showEmergencyHelp(context);
//           },
//           backgroundColor: _primaryColor,
//           foregroundColor: Colors.white,
//           elevation: 4,
//           icon: Icon(Icons.emergency_outlined),
//           label: Text('Emergency Help'),
//         ),
//       ),
//       floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
//     );
//   }

//   void _showEmergencyHelp(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (context) {
//         return Container(
//           margin: EdgeInsets.all(16),
//           decoration: BoxDecoration(
//             color: _cardColor,
//             borderRadius: BorderRadius.circular(20),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.3),
//                 blurRadius: 20,
//                 spreadRadius: 2,
//               ),
//             ],
//           ),
//           child: Padding(
//             padding: EdgeInsets.all(24),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   width: 60,
//                   height: 60,
//                   decoration: BoxDecoration(
//                     color: Colors.red.withOpacity(0.1),
//                     shape: BoxShape.circle,
//                   ),
//                   child: Icon(
//                     Icons.emergency,
//                     size: 30,
//                     color: Colors.red,
//                   ),
//                 ),
//                 SizedBox(height: 16),
//                 Text(
//                   'Emergency Support',
//                   style: TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                     color: _textColor,
//                   ),
//                 ),
//                 SizedBox(height: 8),
//                 Text(
//                   'If you are in crisis or having thoughts of harming yourself, please reach out immediately:',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     color: _textColor.withOpacity(0.7),
//                     fontSize: 14,
//                   ),
//                 ),
//                 SizedBox(height: 20),
//                 _buildEmergencyOption(
//                   'National Suicide Prevention Lifeline',
//                   '988',
//                   Icons.phone,
//                   Colors.red,
//                 ),
//                 SizedBox(height: 12),
//                 _buildEmergencyOption(
//                   'Postpartum Support International',
//                   '1-800-944-4773',
//                   Icons.phone,
//                   _primaryColor,
//                 ),
//                 SizedBox(height: 12),
//                 _buildEmergencyOption(
//                   'Crisis Text Line',
//                   'Text HOME to 741741',
//                   Icons.message,
//                   Colors.green,
//                 ),
//                 SizedBox(height: 20),
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: _primaryColor,
//                       foregroundColor: Colors.white,
//                       padding: EdgeInsets.symmetric(vertical: 16),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                     ),
//                     onPressed: () => Navigator.pop(context),
//                     child: Text('Close'),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildEmergencyOption(String title, String subtitle, IconData icon, Color color) {
//     return Container(
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.05),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withOpacity(0.2)),
//       ),
//       child: ListTile(
//         leading: Container(
//           padding: EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(icon, size: 20, color: color),
//         ),
//         title: Text(
//           title,
//           style: TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.w600,
//             color: _textColor,
//           ),
//         ),
//         subtitle: Text(
//           subtitle,
//           style: TextStyle(
//             fontSize: 12,
//             color: color,
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
//         onTap: () {
//           // Handle emergency contact tap
//           Navigator.pop(context);
//         },
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_ai_toolkit/flutter_ai_toolkit.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class PpdChatScreen extends StatefulWidget {
  const PpdChatScreen({super.key});

  @override
  State<PpdChatScreen> createState() => _PpdChatScreenState();
}

class _PpdChatScreenState extends State<PpdChatScreen> {
  String apiKey = "AIzaSyAN010v4lSqefXpFA7ofWxtVoD58Nm7CTw";

  // PBMC Theme colors
  final Color _primaryColor = Color(0xFF8B6BB1);
  final Color _secondaryColor = Color(0xFF9E85C4);
  final Color _backgroundColor = Color(0xFFF5F3F8);
  final Color _cardColor = Colors.white;
  final Color _textColor = Color(0xFF4A4A4A);

  void _showEmergencyHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emergency,
                    size: 30,
                    color: Colors.red,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Emergency Support',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'If you are in crisis or having thoughts of harming yourself, please reach out immediately:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textColor.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 20),
                _buildEmergencyOption(
                  'National Suicide Prevention Lifeline',
                  '988',
                  Icons.phone,
                  Colors.red,
                ),
                SizedBox(height: 12),
                _buildEmergencyOption(
                  'Postpartum Support International',
                  '1-800-944-4773',
                  Icons.phone,
                  _primaryColor,
                ),
                SizedBox(height: 12),
                _buildEmergencyOption(
                  'Crisis Text Line',
                  'Text HOME to 741741',
                  Icons.message,
                  _secondaryColor,
                ),
                SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmergencyOption(String title, String subtitle, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _textColor,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
        onTap: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PBMCTheme.buildBackground(
        child: Column(
          children: [
            // Custom App Bar
            SafeArea(
              bottom: false,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_primaryColor, _secondaryColor],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.psychology_alt_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "PPD Support Chat",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _textColor,
                            ),
                          ),
                          Text(
                            "Always here to listen 💕",
                            style: TextStyle(
                              fontSize: 12,
                              color: _textColor.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _secondaryColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.medical_services_outlined,
                        size: 20,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Welcome Message
            Container(
              margin: EdgeInsets.all(16),
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.health_and_safety,
                      color: _primaryColor,
                      size: 24,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "PPD Support Assistant",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _primaryColor,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          "Hello 🌸 I'm here to support you through Postpartum Depression (PPD). "
                          "You can share how you feel, and I'll help with kind advice and guidance.",
                          style: TextStyle(
                            fontSize: 14,
                            color: _textColor,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Chat Interface
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: LlmChatView(
                    suggestions: const [
                      "I'm feeling sad and anxious after giving birth.",
                      "How can I manage my mood swings?",
                      "What should I do if I feel disconnected from my baby?",
                      "Can postpartum depression go away on its own?",
                      "When should I talk to a doctor about my feelings?",
                      "I'm having trouble sleeping since delivery.",
                      "How can I ask for help from family members?",
                      "What are some self-care tips for new moms?",
                    ],
                    style: LlmChatViewStyle(
                      backgroundColor: Colors.white,
                      // suggestionChipStyle: SuggestionChipStyle(
                      //   backgroundColor: _primaryColor.withOpacity(0.1),
                      //   textColor: _primaryColor,
                      //   borderRadius: 16,
                      // ),
                      chatInputStyle: ChatInputStyle(
                        hintText: "Share your feelings or ask a question...",
                        hintStyle: TextStyle(
                          color: _textColor.withOpacity(0.5),
                          fontSize: 16,
                        ),
                        textStyle: TextStyle(
                          color: _textColor,
                          fontSize: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: _primaryColor.withOpacity(0.2),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    provider: GeminiProvider(
                      model: GenerativeModel(
                        model: "gemini-2.0-flash",
                        apiKey: apiKey,
                        systemInstruction: Content.system(
                          "You are a compassionate and supportive assistant specialized in helping mothers with Postpartum Depression (PPD). "
                          "Provide emotional support, coping strategies, lifestyle tips, and general guidance on PPD. "
                          "Always respond with empathy, warmth, and understanding. "
                          "Use gentle, encouraging language and include supportive emojis when appropriate. "
                          "Focus on practical advice while being emotionally supportive. "
                          "Encourage seeking help from healthcare professionals when needed. "
                          "Keep responses conversational but informative. "
                          "If a question is unrelated to postpartum depression, gently remind the user that your focus is on postpartum mental health."
                          "Important: Always prioritize emotional safety and never provide medical diagnoses."
                        ),
                      ),
                    ),
                    welcomeMessage: "",
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // Floating Action Button for Emergency Help
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showEmergencyHelp(context);
        },
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: Icon(Icons.emergency_outlined),
        label: Text('Emergency Help'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}