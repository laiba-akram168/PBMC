// // // import 'package:flutter/material.dart';
// // // import 'package:pbmc/constants/pbmc_theme.dart';
// // // import 'package:pbmc/services/stripe_payment_service.dart';
// // // import 'package:iconsax_flutter/iconsax_flutter.dart';

// // // class PaymentConfirmationScreen extends StatefulWidget {
// // //   final Map<String, dynamic> planData;
// // //   final String nutritionistName;

// // //   const PaymentConfirmationScreen({
// // //     super.key,
// // //     required this.planData,
// // //     required this.nutritionistName,
// // //   });

// // //   @override
// // //   State<PaymentConfirmationScreen> createState() =>
// // //       _PaymentConfirmationScreenState();
// // // }

// // // class _PaymentConfirmationScreenState extends State<PaymentConfirmationScreen>
// // //     with SingleTickerProviderStateMixin {
// // //   bool _isProcessing = false;
// // //   late AnimationController _animationController;
// // //   late Animation<double> _fadeAnimation;
// // //   late Animation<double> _scaleAnimation;

// // //   @override
// // //   void initState() {
// // //     super.initState();
// // //     _animationController = AnimationController(
// // //       vsync: this,
// // //       duration: const Duration(milliseconds: 800),
// // //     );

// // //     _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
// // //       CurvedAnimation(
// // //         parent: _animationController,
// // //         curve: const Interval(0, 0.5, curve: Curves.easeIn),
// // //       ),
// // //     );

// // //     _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
// // //       CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
// // //     );

// // //     _animationController.forward();
// // //   }

// // //   @override
// // //   void dispose() {
// // //     _animationController.dispose();
// // //     super.dispose();
// // //   }

// // //   Future<void> _processPayment() async {
// // //     if (_isProcessing) return;

// // //     setState(() => _isProcessing = true);

// // //     try {
// // //       final price = (widget.planData['price'] ?? 0).toDouble();
// // //       final planId = widget.planData['planId'] ?? '';
// // //       final nutritionistId = widget.planData['doctorId'] ?? '';
// // //       final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';

// // //       // Convert PKR to cents (paisa)
// // //       final amountInCents = (price * 100).toInt();

// // //       final success = await StripePaymentService.makePayment(
// // //         context: context,
// // //         amount: amountInCents,
// // //         currency: 'pkr',
// // //         planId: planId,
// // //         nutritionistId: nutritionistId,
// // //         planTitle: planTitle,
// // //         planData: {...widget.planData, 'doctorName': widget.nutritionistName},
// // //       );

// // //       if (success && mounted) {
// // //         // Show success dialog
// // //         _showSuccessDialog();
// // //       }
// // //     } catch (e) {
// // //       if (mounted) {
// // //         ScaffoldMessenger.of(context).showSnackBar(
// // //           SnackBar(
// // //             content: Text('Payment failed: $e'),
// // //             backgroundColor: PBMCTheme.errorColor,
// // //           ),
// // //         );
// // //       }
// // //     } finally {
// // //       if (mounted) {
// // //         setState(() => _isProcessing = false);
// // //       }
// // //     }
// // //   }

// // //   void _showSuccessDialog() {
// // //     showDialog(
// // //       context: context,
// // //       barrierDismissible: false,
// // //       builder: (context) => Dialog(
// // //         backgroundColor: Colors.transparent,
// // //         child: Container(
// // //           padding: const EdgeInsets.all(24),
// // //           decoration: BoxDecoration(
// // //             color: PBMCTheme.cardColor,
// // //             borderRadius: BorderRadius.circular(20),
// // //             boxShadow: [
// // //               BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
// // //             ],
// // //           ),
// // //           child: Column(
// // //             mainAxisSize: MainAxisSize.min,
// // //             children: [
// // //               Container(
// // //                 width: 80,
// // //                 height: 80,
// // //                 decoration: BoxDecoration(
// // //                   shape: BoxShape.circle,
// // //                   color: PBMCTheme.successColor.withOpacity(0.2),
// // //                   border: Border.all(
// // //                     color: PBMCTheme.successColor.withOpacity(0.5),
// // //                     width: 2,
// // //                   ),
// // //                 ),
// // //                 child: const Icon(
// // //                   Icons.check_circle,
// // //                   size: 50,
// // //                   color: PBMCTheme.successColor,
// // //                 ),
// // //               ),
// // //               const SizedBox(height: 20),
// // //               const Text(
// // //                 'Payment Successful!',
// // //                 style: TextStyle(
// // //                   fontSize: 22,
// // //                   fontWeight: FontWeight.bold,
// // //                   color: PBMCTheme.accentColor,
// // //                 ),
// // //               ),
// // //               const SizedBox(height: 16),
// // //               Text(
// // //                 'Your recovery plan has been successfully purchased. You can now view it anytime.',
// // //                 textAlign: TextAlign.center,
// // //                 style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
// // //               ),
// // //               const SizedBox(height: 24),
// // //               SizedBox(
// // //                 width: double.infinity,
// // //                 child: ElevatedButton(
// // //                   style: ElevatedButton.styleFrom(
// // //                     backgroundColor: PBMCTheme.primaryColor,
// // //                     padding: const EdgeInsets.symmetric(vertical: 16),
// // //                     shape: RoundedRectangleBorder(
// // //                       borderRadius: BorderRadius.circular(12),
// // //                     ),
// // //                   ),
// // //                   onPressed: () {
// // //                     // Go back to purchased plans screen
// // //                     Navigator.of(context).pop(); // Close dialog
// // //                     Navigator.of(context).pop(); // Close payment screen
// // //                     Navigator.of(context).pop(); // Close plans list screen
// // //                   },
// // //                   child: const Text(
// // //                     'View My Plans',
// // //                     style: TextStyle(fontSize: 16, color: Colors.white),
// // //                   ),
// // //                 ),
// // //               ),
// // //             ],
// // //           ),
// // //         ),
// // //       ),
// // //     );
// // //   }

// // //   @override
// // //   Widget build(BuildContext context) {
// // //     final price = (widget.planData['price'] ?? 0).toDouble();
// // //     final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';
// // //     final fileName = widget.planData['fileName'] ?? 'N/A';
// // //     final fileSize = ((widget.planData['fileSize'] ?? 0) / 1024)
// // //         .toStringAsFixed(2);

// // //     return Scaffold(
// // //       backgroundColor: PBMCTheme.scaffoldBackground,
// // //       appBar: AppBar(
// // //         backgroundColor: PBMCTheme.cardColor,
// // //         elevation: 0,
// // //         leading: IconButton(
// // //           icon: const Icon(Icons.arrow_back, color: Colors.white),
// // //           onPressed: () => Navigator.pop(context),
// // //         ),
// // //         title: const Text(
// // //           'Confirm Payment',
// // //           style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
// // //         ),
// // //         flexibleSpace: Container(
// // //           decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
// // //         ),
// // //       ),
// // //       body: PBMCTheme.buildBackground(
// // //         withDecorations: true,
// // //         child: AnimatedBuilder(
// // //           animation: _animationController,
// // //           builder: (context, child) {
// // //             return Opacity(
// // //               opacity: _fadeAnimation.value,
// // //               child: Transform.scale(
// // //                 scale: _scaleAnimation.value,
// // //                 child: Column(
// // //                   children: [
// // //                     Expanded(
// // //                       child: SingleChildScrollView(
// // //                         padding: const EdgeInsets.all(20),
// // //                         child: Column(
// // //                           crossAxisAlignment: CrossAxisAlignment.start,
// // //                           children: [
// // //                             // Payment info card
// // //                             Container(
// // //                               padding: const EdgeInsets.all(20),
// // //                               decoration: BoxDecoration(
// // //                                 gradient: LinearGradient(
// // //                                   begin: Alignment.topLeft,
// // //                                   end: Alignment.bottomRight,
// // //                                   colors: [
// // //                                     PBMCTheme.primaryColor.withOpacity(0.9),
// // //                                     PBMCTheme.secondaryColor.withOpacity(0.9),
// // //                                   ],
// // //                                 ),
// // //                                 borderRadius: BorderRadius.circular(20),
// // //                                 boxShadow: [
// // //                                   BoxShadow(
// // //                                     color: PBMCTheme.primaryColor.withOpacity(
// // //                                       0.3,
// // //                                     ),
// // //                                     blurRadius: 12,
// // //                                     offset: const Offset(0, 4),
// // //                                   ),
// // //                                 ],
// // //                               ),
// // //                               child: Column(
// // //                                 children: [
// // //                                   const Icon(
// // //                                     Iconsax.document_text,
// // //                                     size: 60,
// // //                                     color: Colors.white,
// // //                                   ),
// // //                                   const SizedBox(height: 16),
// // //                                   Text(
// // //                                     planTitle,
// // //                                     style: const TextStyle(
// // //                                       fontSize: 22,
// // //                                       fontWeight: FontWeight.bold,
// // //                                       color: Colors.white,
// // //                                     ),
// // //                                     textAlign: TextAlign.center,
// // //                                   ),
// // //                                   const SizedBox(height: 8),
// // //                                   Text(
// // //                                     'By ${widget.nutritionistName}',
// // //                                     style: TextStyle(
// // //                                       fontSize: 16,
// // //                                       color: Colors.white.withOpacity(0.9),
// // //                                     ),
// // //                                     textAlign: TextAlign.center,
// // //                                   ),
// // //                                 ],
// // //                               ),
// // //                             ),
// // //                             const SizedBox(height: 24),

// // //                             // Plan details card
// // //                             Container(
// // //                               padding: const EdgeInsets.all(20),
// // //                               decoration: BoxDecoration(
// // //                                 color: PBMCTheme.cardColor,
// // //                                 borderRadius: BorderRadius.circular(16),
// // //                                 border: Border.all(
// // //                                   color: PBMCTheme.dividerColor,
// // //                                   width: 1,
// // //                                 ),
// // //                               ),
// // //                               child: Column(
// // //                                 crossAxisAlignment: CrossAxisAlignment.start,
// // //                                 children: [
// // //                                   Text(
// // //                                     'Plan Details',
// // //                                     style: TextStyle(
// // //                                       fontSize: 18,
// // //                                       fontWeight: FontWeight.bold,
// // //                                       color: PBMCTheme.textPrimary,
// // //                                     ),
// // //                                   ),
// // //                                   const SizedBox(height: 16),
// // //                                   _buildDetailRow('File Name', fileName),
// // //                                   _buildDetailRow('File Size', '$fileSize KB'),
// // //                                   _buildDetailRow(
// // //                                     'Nutritionist',
// // //                                     widget.nutritionistName,
// // //                                   ),
// // //                                 ],
// // //                               ),
// // //                             ),
// // //                             const SizedBox(height: 24),

// // //                             // Payment summary card
// // //                             Container(
// // //                               padding: const EdgeInsets.all(20),
// // //                               decoration: BoxDecoration(
// // //                                 color: PBMCTheme.cardColor,
// // //                                 borderRadius: BorderRadius.circular(16),
// // //                                 border: Border.all(
// // //                                   color: PBMCTheme.accentColor.withOpacity(0.3),
// // //                                   width: 2,
// // //                                 ),
// // //                               ),
// // //                               child: Column(
// // //                                 crossAxisAlignment: CrossAxisAlignment.start,
// // //                                 children: [
// // //                                   Text(
// // //                                     'Payment Summary',
// // //                                     style: TextStyle(
// // //                                       fontSize: 18,
// // //                                       fontWeight: FontWeight.bold,
// // //                                       color: PBMCTheme.textPrimary,
// // //                                     ),
// // //                                   ),
// // //                                   const SizedBox(height: 16),
// // //                                   Row(
// // //                                     mainAxisAlignment:
// // //                                         MainAxisAlignment.spaceBetween,
// // //                                     children: [
// // //                                       Text(
// // //                                         'Plan Price',
// // //                                         style: TextStyle(
// // //                                           fontSize: 16,
// // //                                           color: PBMCTheme.textSecondary,
// // //                                         ),
// // //                                       ),
// // //                                       Text(
// // //                                         'PKR $price',
// // //                                         style: TextStyle(
// // //                                           fontSize: 16,
// // //                                           color: PBMCTheme.textPrimary,
// // //                                         ),
// // //                                       ),
// // //                                     ],
// // //                                   ),
// // //                                   const Divider(height: 24),
// // //                                   Row(
// // //                                     mainAxisAlignment:
// // //                                         MainAxisAlignment.spaceBetween,
// // //                                     children: [
// // //                                       const Text(
// // //                                         'Total Amount',
// // //                                         style: TextStyle(
// // //                                           fontSize: 20,
// // //                                           fontWeight: FontWeight.bold,
// // //                                           color: PBMCTheme.accentColor,
// // //                                         ),
// // //                                       ),
// // //                                       Text(
// // //                                         'PKR $price',
// // //                                         style: const TextStyle(
// // //                                           fontSize: 24,
// // //                                           fontWeight: FontWeight.bold,
// // //                                           color: PBMCTheme.accentColor,
// // //                                         ),
// // //                                       ),
// // //                                     ],
// // //                                   ),
// // //                                 ],
// // //                               ),
// // //                             ),
// // //                             const SizedBox(height: 24),

// // //                             // Payment info
// // //                             Container(
// // //                               padding: const EdgeInsets.all(16),
// // //                               decoration: BoxDecoration(
// // //                                 color: PBMCTheme.primaryColor.withOpacity(0.1),
// // //                                 borderRadius: BorderRadius.circular(12),
// // //                                 border: Border.all(
// // //                                   color: PBMCTheme.primaryColor.withOpacity(
// // //                                     0.3,
// // //                                   ),
// // //                                   width: 1,
// // //                                 ),
// // //                               ),
// // //                               child: Row(
// // //                                 children: [
// // //                                   const Icon(
// // //                                     Iconsax.shield_tick,
// // //                                     color: PBMCTheme.primaryColor,
// // //                                     size: 24,
// // //                                   ),
// // //                                   const SizedBox(width: 12),
// // //                                   Expanded(
// // //                                     child: Text(
// // //                                       'Secure payment powered by Stripe. Your payment information is encrypted and secure.',
// // //                                       style: TextStyle(
// // //                                         fontSize: 13,
// // //                                         color: PBMCTheme.textSecondary,
// // //                                       ),
// // //                                     ),
// // //                                   ),
// // //                                 ],
// // //                               ),
// // //                             ),
// // //                           ],
// // //                         ),
// // //                       ),
// // //                     ),

// // //                     // Payment button
// // //                     Container(
// // //                       padding: const EdgeInsets.all(20),
// // //                       decoration: BoxDecoration(
// // //                         color: PBMCTheme.cardColor,
// // //                         boxShadow: [
// // //                           BoxShadow(
// // //                             color: Colors.black.withOpacity(0.2),
// // //                             blurRadius: 10,
// // //                             offset: const Offset(0, -2),
// // //                           ),
// // //                         ],
// // //                       ),
// // //                       child: SafeArea(
// // //                         top: false,
// // //                         child: Container(
// // //                           decoration: BoxDecoration(
// // //                             gradient: PBMCTheme.primaryGradient,
// // //                             borderRadius: BorderRadius.circular(16),
// // //                             boxShadow: [
// // //                               BoxShadow(
// // //                                 color: PBMCTheme.primaryColor.withOpacity(0.4),
// // //                                 blurRadius: 12,
// // //                                 offset: const Offset(0, 4),
// // //                               ),
// // //                             ],
// // //                           ),
// // //                           child: ElevatedButton(
// // //                             onPressed: _isProcessing ? null : _processPayment,
// // //                             style: ElevatedButton.styleFrom(
// // //                               backgroundColor: Colors.transparent,
// // //                               shadowColor: Colors.transparent,
// // //                               minimumSize: const Size(double.infinity, 56),
// // //                               shape: RoundedRectangleBorder(
// // //                                 borderRadius: BorderRadius.circular(16),
// // //                               ),
// // //                             ),
// // //                             child: _isProcessing
// // //                                 ? const SizedBox(
// // //                                     height: 24,
// // //                                     width: 24,
// // //                                     child: CircularProgressIndicator(
// // //                                       color: Colors.white,
// // //                                       strokeWidth: 2,
// // //                                     ),
// // //                                   )
// // //                                 : Row(
// // //                                     mainAxisAlignment: MainAxisAlignment.center,
// // //                                     children: [
// // //                                       const Icon(
// // //                                         Iconsax.card,
// // //                                         color: Colors.white,
// // //                                         size: 24,
// // //                                       ),
// // //                                       const SizedBox(width: 12),
// // //                                       Text(
// // //                                         'Pay PKR $price',
// // //                                         style: const TextStyle(
// // //                                           color: Colors.white,
// // //                                           fontWeight: FontWeight.bold,
// // //                                           fontSize: 18,
// // //                                         ),
// // //                                       ),
// // //                                     ],
// // //                                   ),
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     ),
// // //                   ],
// // //                 ),
// // //               ),
// // //             );
// // //           },
// // //         ),
// // //       ),
// // //     );
// // //   }

// // //   Widget _buildDetailRow(String label, String value) {
// // //     return Padding(
// // //       padding: const EdgeInsets.only(bottom: 12),
// // //       child: Row(
// // //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //         children: [
// // //           Text(
// // //             label,
// // //             style: TextStyle(fontSize: 15, color: PBMCTheme.textSecondary),
// // //           ),
// // //           Flexible(
// // //             child: Text(
// // //               value,
// // //               style: TextStyle(
// // //                 fontSize: 15,
// // //                 fontWeight: FontWeight.w600,
// // //                 color: PBMCTheme.textPrimary,
// // //               ),
// // //               textAlign: TextAlign.right,
// // //               maxLines: 2,
// // //               overflow: TextOverflow.ellipsis,
// // //             ),
// // //           ),
// // //         ],
// // //       ),
// // //     );
// // //   }
// // // }
// // import 'dart:convert';
// // import 'dart:developer';
// // import 'package:flutter/material.dart';
// // import 'package:pbmc/constants/pbmc_theme.dart';
// // import 'package:pbmc/services/stripe_payment_service.dart';
// // import 'package:iconsax_flutter/iconsax_flutter.dart';
// // import 'package:http/http.dart' as http;

// // class PaymentConfirmationScreen extends StatefulWidget {
// //   final Map<String, dynamic> planData;
// //   final String nutritionistName;

// //   const PaymentConfirmationScreen({
// //     super.key,
// //     required this.planData,
// //     required this.nutritionistName,
// //   });

// //   @override
// //   State<PaymentConfirmationScreen> createState() =>
// //       _PaymentConfirmationScreenState();
// // }

// // class _PaymentConfirmationScreenState extends State<PaymentConfirmationScreen>
// //     with SingleTickerProviderStateMixin {
// //   bool _isProcessing = false;
// //   late AnimationController _animationController;
// //   late Animation<double> _fadeAnimation;
// //   late Animation<double> _scaleAnimation;

// //   @override
// //   void initState() {
// //     super.initState();
// //     _animationController = AnimationController(
// //       vsync: this,
// //       duration: const Duration(milliseconds: 800),
// //     );

// //     _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
// //       CurvedAnimation(
// //         parent: _animationController,
// //         curve: const Interval(0, 0.5, curve: Curves.easeIn),
// //       ),
// //     );

// //     _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
// //       CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
// //     );

// //     _animationController.forward();
// //   }

// //   @override
// //   void dispose() {
// //     _animationController.dispose();
// //     super.dispose();
// //   }

// //   Future<void> sendWhatsAppMessage({
// //     required String phoneNumber,
// //     required String message,
// //   }) async {
// //     try {
// //       // Twilio WhatsApp API credentials
// //       const accountSid = 'ACbfb92d2f09ef850e79d0971f63559e54';
// //       const authToken = '8b20c025585e611e50c37362eb79b388';
// //       const fromWhatsAppNumber = 'whatsapp:+14155238886'; // Twilio WhatsApp sandbox number

// //       log('🔵 Starting WhatsApp message send...');
// //       log('🔵 To: $phoneNumber');

// //       // Clean the phone number and format for WhatsApp
// //       final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
// //       final toWhatsAppNumber = 'whatsapp:$cleanNumber';

// //       log('🔵 Formatted To: $toWhatsAppNumber');
// //       log('🔵 From: $fromWhatsAppNumber');

// //       // Create authorization header (Basic Auth)
// //       final credentials = base64Encode(utf8.encode('$accountSid:$authToken'));

// //       // Twilio API endpoint
// //       final url = Uri.parse(
// //         'https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json',
// //       );

// //       log('🔵 Sending request to Twilio...');

// //       // Send WhatsApp message via Twilio API
// //       final response = await http.post(
// //         url,
// //         headers: {
// //           'Authorization': 'Basic $credentials',
// //           'Content-Type': 'application/x-www-form-urlencoded',
// //         },
// //         body: {
// //           'From': fromWhatsAppNumber,
// //           'To': toWhatsAppNumber,
// //           'Body': message,
// //         },
// //       );

// //       log('🔵 Response Status: ${response.statusCode}');
// //       log('🔵 Response Body: ${response.body}');

// //       if (response.statusCode == 200 || response.statusCode == 201) {
// //         log('✅ WhatsApp message sent successfully!');
// //         if (mounted) {
// //           ScaffoldMessenger.of(context).showSnackBar(
// //             const SnackBar(
// //               content: Text('WhatsApp notification sent!'),
// //               backgroundColor: Colors.green,
// //               duration: Duration(seconds: 2),
// //             ),
// //           );
// //         }
// //       } else {
// //         log('❌ Failed to send WhatsApp message');
// //         log('❌ Error response: ${response.body}');

// //         // Try to parse error message
// //         try {
// //           final errorData = jsonDecode(response.body);
// //           final errorMsg = errorData['message'] ?? 'Unknown error';
// //           log('❌ Twilio Error: $errorMsg');
// //         } catch (e) {
// //           log('❌ Could not parse error');
// //         }
// //       }
// //     } catch (e, stackTrace) {
// //       log('❌ Exception in sendWhatsAppMessage: $e');
// //       log('❌ Stack trace: $stackTrace');
// //     }
// //   }

// //   Future<void> _processPayment() async {
// //     if (_isProcessing) return;

// //     setState(() => _isProcessing = true);

// //     try {
// //       final price = (widget.planData['price'] ?? 0).toDouble();
// //       final planId = widget.planData['planId'] ?? '';
// //       final nutritionistId = widget.planData['doctorId'] ?? '';
// //       final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';

// //       // Convert PKR to cents (paisa)
// //       final amountInCents = (price * 100).toInt();

// //       final success = await StripePaymentService.makePayment(
// //         context: context,
// //         amount: amountInCents,
// //         currency: 'pkr',
// //         planId: planId,
// //         nutritionistId: nutritionistId,
// //         planTitle: planTitle,
// //         planData: {...widget.planData, 'doctorName': widget.nutritionistName},
// //       );

// //       if (success && mounted) {
// //         // Send WhatsApp notification after successful payment
// //         log('🔵 Sending WhatsApp message...');
// //         try{

// //         await sendWhatsAppMessage(
// //           phoneNumber: '+923136306294',
// //           message: 'Hi, Welcome to PBMC! Thanks for purchasing the Recovery Plan: $planTitle. Your plan is now available.',
// //         );
// //         }catch(e){
// //           print("Error Sending Message : "+e.toString());
// //         }

// //         // Show success dialog
// //         _showSuccessDialog();
// //       }
// //     } catch (e) {
// //       if (mounted) {
// //         ScaffoldMessenger.of(context).showSnackBar(
// //           SnackBar(
// //             content: Text('Payment failed: $e'),
// //             backgroundColor: PBMCTheme.errorColor,
// //           ),
// //         );
// //       }
// //     } finally {
// //       if (mounted) {
// //         setState(() => _isProcessing = false);
// //       }
// //     }
// //   }

// //   void _showSuccessDialog() {
// //     showDialog(
// //       context: context,
// //       barrierDismissible: false,
// //       builder: (context) => Dialog(
// //         backgroundColor: Colors.transparent,
// //         child: Container(
// //           padding: const EdgeInsets.all(24),
// //           decoration: BoxDecoration(
// //             color: PBMCTheme.cardColor,
// //             borderRadius: BorderRadius.circular(20),
// //             boxShadow: [
// //               BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
// //             ],
// //           ),
// //           child: Column(
// //             mainAxisSize: MainAxisSize.min,
// //             children: [
// //               Container(
// //                 width: 80,
// //                 height: 80,
// //                 decoration: BoxDecoration(
// //                   shape: BoxShape.circle,
// //                   color: PBMCTheme.successColor.withOpacity(0.2),
// //                   border: Border.all(
// //                     color: PBMCTheme.successColor.withOpacity(0.5),
// //                     width: 2,
// //                   ),
// //                 ),
// //                 child: const Icon(
// //                   Icons.check_circle,
// //                   size: 50,
// //                   color: PBMCTheme.successColor,
// //                 ),
// //               ),
// //               const SizedBox(height: 20),
// //               const Text(
// //                 'Payment Successful!',
// //                 style: TextStyle(
// //                   fontSize: 22,
// //                   fontWeight: FontWeight.bold,
// //                   color: PBMCTheme.accentColor,
// //                 ),
// //               ),
// //               const SizedBox(height: 16),
// //               Text(
// //                 'Your recovery plan has been successfully purchased. You can now view it anytime.',
// //                 textAlign: TextAlign.center,
// //                 style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
// //               ),
// //               const SizedBox(height: 24),
// //               SizedBox(
// //                 width: double.infinity,
// //                 child: ElevatedButton(
// //                   style: ElevatedButton.styleFrom(
// //                     backgroundColor: PBMCTheme.primaryColor,
// //                     padding: const EdgeInsets.symmetric(vertical: 16),
// //                     shape: RoundedRectangleBorder(
// //                       borderRadius: BorderRadius.circular(12),
// //                     ),
// //                   ),
// //                   onPressed: () {
// //                     // Go back to purchased plans screen
// //                     Navigator.of(context).pop(); // Close dialog
// //                     Navigator.of(context).pop(); // Close payment screen
// //                     Navigator.of(context).pop(); // Close plans list screen
// //                   },
// //                   child: const Text(
// //                     'View My Plans',
// //                     style: TextStyle(fontSize: 16, color: Colors.white),
// //                   ),
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     final price = (widget.planData['price'] ?? 0).toDouble();
// //     final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';
// //     final fileName = widget.planData['fileName'] ?? 'N/A';
// //     final fileSize = ((widget.planData['fileSize'] ?? 0) / 1024)
// //         .toStringAsFixed(2);

// //     return Scaffold(
// //       backgroundColor: PBMCTheme.scaffoldBackground,
// //       appBar: AppBar(
// //         backgroundColor: PBMCTheme.cardColor,
// //         elevation: 0,
// //         leading: IconButton(
// //           icon: const Icon(Icons.arrow_back, color: Colors.white),
// //           onPressed: () => Navigator.pop(context),
// //         ),
// //         title: const Text(
// //           'Confirm Payment',
// //           style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
// //         ),
// //         flexibleSpace: Container(
// //           decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
// //         ),
// //       ),
// //       body: PBMCTheme.buildBackground(
// //         withDecorations: true,
// //         child: AnimatedBuilder(
// //           animation: _animationController,
// //           builder: (context, child) {
// //             return Opacity(
// //               opacity: _fadeAnimation.value,
// //               child: Transform.scale(
// //                 scale: _scaleAnimation.value,
// //                 child: Column(
// //                   children: [
// //                     Expanded(
// //                       child: SingleChildScrollView(
// //                         padding: const EdgeInsets.all(20),
// //                         child: Column(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             // Payment info card
// //                             Container(
// //                               padding: const EdgeInsets.all(20),
// //                               decoration: BoxDecoration(
// //                                 gradient: LinearGradient(
// //                                   begin: Alignment.topLeft,
// //                                   end: Alignment.bottomRight,
// //                                   colors: [
// //                                     PBMCTheme.primaryColor.withOpacity(0.9),
// //                                     PBMCTheme.secondaryColor.withOpacity(0.9),
// //                                   ],
// //                                 ),
// //                                 borderRadius: BorderRadius.circular(20),
// //                                 boxShadow: [
// //                                   BoxShadow(
// //                                     color: PBMCTheme.primaryColor.withOpacity(
// //                                       0.3,
// //                                     ),
// //                                     blurRadius: 12,
// //                                     offset: const Offset(0, 4),
// //                                   ),
// //                                 ],
// //                               ),
// //                               child: Column(
// //                                 children: [
// //                                   const Icon(
// //                                     Iconsax.document_text,
// //                                     size: 60,
// //                                     color: Colors.white,
// //                                   ),
// //                                   const SizedBox(height: 16),
// //                                   Text(
// //                                     planTitle,
// //                                     style: const TextStyle(
// //                                       fontSize: 22,
// //                                       fontWeight: FontWeight.bold,
// //                                       color: Colors.white,
// //                                     ),
// //                                     textAlign: TextAlign.center,
// //                                   ),
// //                                   const SizedBox(height: 8),
// //                                   Text(
// //                                     'By ${widget.nutritionistName}',
// //                                     style: TextStyle(
// //                                       fontSize: 16,
// //                                       color: Colors.white.withOpacity(0.9),
// //                                     ),
// //                                     textAlign: TextAlign.center,
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),
// //                             const SizedBox(height: 24),

// //                             // Plan details card
// //                             Container(
// //                               padding: const EdgeInsets.all(20),
// //                               decoration: BoxDecoration(
// //                                 color: PBMCTheme.cardColor,
// //                                 borderRadius: BorderRadius.circular(16),
// //                                 border: Border.all(
// //                                   color: PBMCTheme.dividerColor,
// //                                   width: 1,
// //                                 ),
// //                               ),
// //                               child: Column(
// //                                 crossAxisAlignment: CrossAxisAlignment.start,
// //                                 children: [
// //                                   Text(
// //                                     'Plan Details',
// //                                     style: TextStyle(
// //                                       fontSize: 18,
// //                                       fontWeight: FontWeight.bold,
// //                                       color: PBMCTheme.textPrimary,
// //                                     ),
// //                                   ),
// //                                   const SizedBox(height: 16),
// //                                   _buildDetailRow('File Name', fileName),
// //                                   _buildDetailRow('File Size', '$fileSize KB'),
// //                                   _buildDetailRow(
// //                                     'Nutritionist',
// //                                     widget.nutritionistName,
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),
// //                             const SizedBox(height: 24),

// //                             // Payment summary card
// //                             Container(
// //                               padding: const EdgeInsets.all(20),
// //                               decoration: BoxDecoration(
// //                                 color: PBMCTheme.cardColor,
// //                                 borderRadius: BorderRadius.circular(16),
// //                                 border: Border.all(
// //                                   color: PBMCTheme.accentColor.withOpacity(0.3),
// //                                   width: 2,
// //                                 ),
// //                               ),
// //                               child: Column(
// //                                 crossAxisAlignment: CrossAxisAlignment.start,
// //                                 children: [
// //                                   Text(
// //                                     'Payment Summary',
// //                                     style: TextStyle(
// //                                       fontSize: 18,
// //                                       fontWeight: FontWeight.bold,
// //                                       color: PBMCTheme.textPrimary,
// //                                     ),
// //                                   ),
// //                                   const SizedBox(height: 16),
// //                                   Row(
// //                                     mainAxisAlignment:
// //                                         MainAxisAlignment.spaceBetween,
// //                                     children: [
// //                                       Text(
// //                                         'Plan Price',
// //                                         style: TextStyle(
// //                                           fontSize: 16,
// //                                           color: PBMCTheme.textSecondary,
// //                                         ),
// //                                       ),
// //                                       Text(
// //                                         'PKR $price',
// //                                         style: TextStyle(
// //                                           fontSize: 16,
// //                                           color: PBMCTheme.textPrimary,
// //                                         ),
// //                                       ),
// //                                     ],
// //                                   ),
// //                                   const Divider(height: 24),
// //                                   Row(
// //                                     mainAxisAlignment:
// //                                         MainAxisAlignment.spaceBetween,
// //                                     children: [
// //                                       const Text(
// //                                         'Total Amount',
// //                                         style: TextStyle(
// //                                           fontSize: 20,
// //                                           fontWeight: FontWeight.bold,
// //                                           color: PBMCTheme.accentColor,
// //                                         ),
// //                                       ),
// //                                       Text(
// //                                         'PKR $price',
// //                                         style: const TextStyle(
// //                                           fontSize: 24,
// //                                           fontWeight: FontWeight.bold,
// //                                           color: PBMCTheme.accentColor,
// //                                         ),
// //                                       ),
// //                                     ],
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),
// //                             const SizedBox(height: 24),

// //                             // Payment info
// //                             Container(
// //                               padding: const EdgeInsets.all(16),
// //                               decoration: BoxDecoration(
// //                                 color: PBMCTheme.primaryColor.withOpacity(0.1),
// //                                 borderRadius: BorderRadius.circular(12),
// //                                 border: Border.all(
// //                                   color: PBMCTheme.primaryColor.withOpacity(
// //                                     0.3,
// //                                   ),
// //                                   width: 1,
// //                                 ),
// //                               ),
// //                               child: Row(
// //                                 children: [
// //                                   const Icon(
// //                                     Iconsax.shield_tick,
// //                                     color: PBMCTheme.primaryColor,
// //                                     size: 24,
// //                                   ),
// //                                   const SizedBox(width: 12),
// //                                   Expanded(
// //                                     child: Text(
// //                                       'Secure payment powered by Stripe. Your payment information is encrypted and secure.',
// //                                       style: TextStyle(
// //                                         fontSize: 13,
// //                                         color: PBMCTheme.textSecondary,
// //                                       ),
// //                                     ),
// //                                   ),
// //                                 ],
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     ),

// //                     // Payment button
// //                     Container(
// //                       padding: const EdgeInsets.all(20),
// //                       decoration: BoxDecoration(
// //                         color: PBMCTheme.cardColor,
// //                         boxShadow: [
// //                           BoxShadow(
// //                             color: Colors.black.withOpacity(0.2),
// //                             blurRadius: 10,
// //                             offset: const Offset(0, -2),
// //                           ),
// //                         ],
// //                       ),
// //                       child: SafeArea(
// //                         top: false,
// //                         child: Container(
// //                           decoration: BoxDecoration(
// //                             gradient: PBMCTheme.primaryGradient,
// //                             borderRadius: BorderRadius.circular(16),
// //                             boxShadow: [
// //                               BoxShadow(
// //                                 color: PBMCTheme.primaryColor.withOpacity(0.4),
// //                                 blurRadius: 12,
// //                                 offset: const Offset(0, 4),
// //                               ),
// //                             ],
// //                           ),
// //                           child: ElevatedButton(
// //                             onPressed: _isProcessing ? null : _processPayment,
// //                             style: ElevatedButton.styleFrom(
// //                               backgroundColor: Colors.transparent,
// //                               shadowColor: Colors.transparent,
// //                               minimumSize: const Size(double.infinity, 56),
// //                               shape: RoundedRectangleBorder(
// //                                 borderRadius: BorderRadius.circular(16),
// //                               ),
// //                             ),
// //                             child: _isProcessing
// //                                 ? const SizedBox(
// //                                     height: 24,
// //                                     width: 24,
// //                                     child: CircularProgressIndicator(
// //                                       color: Colors.white,
// //                                       strokeWidth: 2,
// //                                     ),
// //                                   )
// //                                 : Row(
// //                                     mainAxisAlignment: MainAxisAlignment.center,
// //                                     children: [
// //                                       const Icon(
// //                                         Iconsax.card,
// //                                         color: Colors.white,
// //                                         size: 24,
// //                                       ),
// //                                       const SizedBox(width: 12),
// //                                       Text(
// //                                         'Pay PKR $price',
// //                                         style: const TextStyle(
// //                                           color: Colors.white,
// //                                           fontWeight: FontWeight.bold,
// //                                           fontSize: 18,
// //                                         ),
// //                                       ),
// //                                     ],
// //                                   ),
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //             );
// //           },
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildDetailRow(String label, String value) {
// //     return Padding(
// //       padding: const EdgeInsets.only(bottom: 12),
// //       child: Row(
// //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //         children: [
// //           Text(
// //             label,
// //             style: TextStyle(fontSize: 15, color: PBMCTheme.textSecondary),
// //           ),
// //           Flexible(
// //             child: Text(
// //               value,
// //               style: TextStyle(
// //                 fontSize: 15,
// //                 fontWeight: FontWeight.w600,
// //                 color: PBMCTheme.textPrimary,
// //               ),
// //               textAlign: TextAlign.right,
// //               maxLines: 2,
// //               overflow: TextOverflow.ellipsis,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }
// import 'dart:convert';
// import 'dart:developer';
// import 'package:flutter/material.dart';
// import 'package:pbmc/constants/pbmc_theme.dart';
// import 'package:pbmc/services/stripe_payment_service.dart';
// import 'package:iconsax_flutter/iconsax_flutter.dart';
// import 'package:http/http.dart' as http;
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// class PaymentConfirmationScreen extends StatefulWidget {
//   final Map<String, dynamic> planData;
//   final String nutritionistName;

//   const PaymentConfirmationScreen({
//     super.key,
//     required this.planData,
//     required this.nutritionistName,
//   });

//   @override
//   State<PaymentConfirmationScreen> createState() =>
//       _PaymentConfirmationScreenState();
// }

// class _PaymentConfirmationScreenState extends State<PaymentConfirmationScreen>
//     with SingleTickerProviderStateMixin {
//   bool _isProcessing = false;
//   late AnimationController _animationController;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _scaleAnimation;

//   @override
//   void initState() {
//     super.initState();
//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );

//     _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(
//         parent: _animationController,
//         curve: const Interval(0, 0.5, curve: Curves.easeIn),
//       ),
//     );

//     _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
//       CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
//     );

//     _animationController.forward();
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }

//   Future<void> sendWhatsAppMessage({
//     required String phoneNumber,
//     required String message,
//   }) async {
//     try {
//       // Twilio WhatsApp API credentials
//       const accountSid = 'ACbfb92d2f09ef850e79d0971f63559e54';
//       const authToken = '8b20c025585e611e50c37362eb79b388';
//       const fromWhatsAppNumber =
//           'whatsapp:+14155238886'; // Twilio WhatsApp sandbox number

//       log('🔵 Starting WhatsApp message send...');
//       log('🔵 To: $phoneNumber');

//       // Clean the phone number and format for WhatsApp
//       final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
//       final toWhatsAppNumber = 'whatsapp:$cleanNumber';

//       log('🔵 Formatted To: $toWhatsAppNumber');
//       log('🔵 From: $fromWhatsAppNumber');

//       // Create authorization header (Basic Auth)
//       final credentials = base64Encode(utf8.encode('$accountSid:$authToken'));

//       // Twilio API endpoint
//       final url = Uri.parse(
//         'https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json',
//       );

//       log('🔵 Sending request to Twilio...');

//       // Send WhatsApp message via Twilio API
//       final response = await http.post(
//         url,
//         headers: {
//           'Authorization': 'Basic $credentials',
//           'Content-Type': 'application/x-www-form-urlencoded',
//         },
//         body: {
//           'From': fromWhatsAppNumber,
//           'To': toWhatsAppNumber,
//           'Body': message,
//         },
//       );

//       log('🔵 Response Status: ${response.statusCode}');
//       log('🔵 Response Body: ${response.body}');

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         log('✅ WhatsApp message sent successfully!');
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('WhatsApp notification sent!'),
//               backgroundColor: Colors.green,
//               duration: Duration(seconds: 2),
//             ),
//           );
//         }
//       } else {
//         log('❌ Failed to send WhatsApp message');
//         log('❌ Error response: ${response.body}');

//         // Try to parse error message
//         try {
//           final errorData = jsonDecode(response.body);
//           final errorMsg = errorData['message'] ?? 'Unknown error';
//           log('❌ Twilio Error: $errorMsg');
//         } catch (e) {
//           log('❌ Could not parse error');
//         }
//       }
//     } catch (e, stackTrace) {
//       log('❌ Exception in sendWhatsAppMessage: $e');
//       log('❌ Stack trace: $stackTrace');
//     }
//   }

//   Future<void> _processPayment() async {
//     if (_isProcessing) return;

//     setState(() => _isProcessing = true);

//     try {
//       final price = (widget.planData['price'] ?? 0).toDouble();
//       final planId = widget.planData['planId'] ?? '';
//       final nutritionistId = widget.planData['doctorId'] ?? '';
//       final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';

//       // Convert PKR to cents (paisa)
//       final amountInCents = (price * 100).toInt();

//       final success = await StripePaymentService.makePayment(
//         context: context,
//         amount: amountInCents,
//         currency: 'pkr',
//         planId: planId,
//         nutritionistId: nutritionistId,
//         planTitle: planTitle,
//         planData: {...widget.planData, 'doctorName': widget.nutritionistName},
//       );

//       if (success && mounted) {
//         // Fetch user's phone number and send WhatsApp notification
//         log('🔵 Fetching user phone number...');
//         try {
//           final user = FirebaseAuth.instance.currentUser;
//           if (user != null) {
//             final userDoc = await FirebaseFirestore.instance
//                 .collection('users')
//                 .doc(user.uid)
//                 .get();

//             final phoneNumber = userDoc.data()?['phone'] ?? '';

//             if (phoneNumber.isNotEmpty) {
//               log('🔵 Sending WhatsApp message to: $phoneNumber');
//               await sendWhatsAppMessage(
//                 phoneNumber: phoneNumber,
//                 message:
//                     'Hi, Welcome to PBMC! Thanks for purchasing the Recovery Plan: $planTitle. Your plan is now available.',
//               );
//             } else {
//               log('⚠️ User phone number not found in profile');
//             }
//           }
//         } catch (e) {
//           log('❌ Error fetching phone number or sending WhatsApp: $e');
//         }

//         // Show success dialog
//         _showSuccessDialog();
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Payment failed: $e'),
//             backgroundColor: PBMCTheme.errorColor,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() => _isProcessing = false);
//       }
//     }
//   }

//   void _showSuccessDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => Dialog(
//         backgroundColor: Colors.transparent,
//         child: Container(
//           padding: const EdgeInsets.all(24),
//           decoration: BoxDecoration(
//             color: PBMCTheme.cardColor,
//             borderRadius: BorderRadius.circular(20),
//             boxShadow: [
//               BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
//             ],
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Container(
//                 width: 80,
//                 height: 80,
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: PBMCTheme.successColor.withOpacity(0.2),
//                   border: Border.all(
//                     color: PBMCTheme.successColor.withOpacity(0.5),
//                     width: 2,
//                   ),
//                 ),
//                 child: const Icon(
//                   Icons.check_circle,
//                   size: 50,
//                   color: PBMCTheme.successColor,
//                 ),
//               ),
//               const SizedBox(height: 20),
//               const Text(
//                 'Payment Successful!',
//                 style: TextStyle(
//                   fontSize: 22,
//                   fontWeight: FontWeight.bold,
//                   color: PBMCTheme.accentColor,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'Your recovery plan has been successfully purchased. You can now view it anytime.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
//               ),
//               const SizedBox(height: 24),
//               SizedBox(
//                 width: double.infinity,
//                 child: ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: PBMCTheme.primaryColor,
//                     padding: const EdgeInsets.symmetric(vertical: 16),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   onPressed: () {
//                     // Go back to purchased plans screen
//                     Navigator.of(context).pop(); // Close dialog
//                     Navigator.of(context).pop(); // Close payment screen
//                     Navigator.of(context).pop(); // Close plans list screen
//                   },
//                   child: const Text(
//                     'View My Plans',
//                     style: TextStyle(fontSize: 16, color: Colors.white),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final price = (widget.planData['price'] ?? 0).toDouble();
//     final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';
//     final fileName = widget.planData['fileName'] ?? 'N/A';
//     final fileSize = ((widget.planData['fileSize'] ?? 0) / 1024)
//         .toStringAsFixed(2);

//     return Scaffold(
//       backgroundColor: PBMCTheme.scaffoldBackground,
//       appBar: AppBar(
//         backgroundColor: PBMCTheme.cardColor,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.white),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: const Text(
//           'Confirm Payment',
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
//         ),
//         flexibleSpace: Container(
//           decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
//         ),
//       ),
//       body: PBMCTheme.buildBackground(
//         withDecorations: true,
//         child: AnimatedBuilder(
//           animation: _animationController,
//           builder: (context, child) {
//             return Opacity(
//               opacity: _fadeAnimation.value,
//               child: Transform.scale(
//                 scale: _scaleAnimation.value,
//                 child: Column(
//                   children: [
//                     Expanded(
//                       child: SingleChildScrollView(
//                         padding: const EdgeInsets.all(20),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // Payment info card
//                             Container(
//                               padding: const EdgeInsets.all(20),
//                               decoration: BoxDecoration(
//                                 gradient: LinearGradient(
//                                   begin: Alignment.topLeft,
//                                   end: Alignment.bottomRight,
//                                   colors: [
//                                     PBMCTheme.primaryColor.withOpacity(0.9),
//                                     PBMCTheme.secondaryColor.withOpacity(0.9),
//                                   ],
//                                 ),
//                                 borderRadius: BorderRadius.circular(20),
//                                 boxShadow: [
//                                   BoxShadow(
//                                     color: PBMCTheme.primaryColor.withOpacity(
//                                       0.3,
//                                     ),
//                                     blurRadius: 12,
//                                     offset: const Offset(0, 4),
//                                   ),
//                                 ],
//                               ),
//                               child: Column(
//                                 children: [
//                                   const Icon(
//                                     Iconsax.document_text,
//                                     size: 60,
//                                     color: Colors.white,
//                                   ),
//                                   const SizedBox(height: 16),
//                                   Text(
//                                     planTitle,
//                                     style: const TextStyle(
//                                       fontSize: 22,
//                                       fontWeight: FontWeight.bold,
//                                       color: Colors.white,
//                                     ),
//                                     textAlign: TextAlign.center,
//                                   ),
//                                   const SizedBox(height: 8),
//                                   Text(
//                                     'By ${widget.nutritionistName}',
//                                     style: TextStyle(
//                                       fontSize: 16,
//                                       color: Colors.white.withOpacity(0.9),
//                                     ),
//                                     textAlign: TextAlign.center,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const SizedBox(height: 24),

//                             // Plan details card
//                             Container(
//                               padding: const EdgeInsets.all(20),
//                               decoration: BoxDecoration(
//                                 color: PBMCTheme.cardColor,
//                                 borderRadius: BorderRadius.circular(16),
//                                 border: Border.all(
//                                   color: PBMCTheme.dividerColor,
//                                   width: 1,
//                                 ),
//                               ),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'Plan Details',
//                                     style: TextStyle(
//                                       fontSize: 18,
//                                       fontWeight: FontWeight.bold,
//                                       color: PBMCTheme.textPrimary,
//                                     ),
//                                   ),
//                                   const SizedBox(height: 16),
//                                   _buildDetailRow('File Name', fileName),
//                                   _buildDetailRow('File Size', '$fileSize KB'),
//                                   _buildDetailRow(
//                                     'Nutritionist',
//                                     widget.nutritionistName,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const SizedBox(height: 24),

//                             // Payment summary card
//                             Container(
//                               padding: const EdgeInsets.all(20),
//                               decoration: BoxDecoration(
//                                 color: PBMCTheme.cardColor,
//                                 borderRadius: BorderRadius.circular(16),
//                                 border: Border.all(
//                                   color: PBMCTheme.accentColor.withOpacity(0.3),
//                                   width: 2,
//                                 ),
//                               ),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'Payment Summary',
//                                     style: TextStyle(
//                                       fontSize: 18,
//                                       fontWeight: FontWeight.bold,
//                                       color: PBMCTheme.textPrimary,
//                                     ),
//                                   ),
//                                   const SizedBox(height: 16),
//                                   Row(
//                                     mainAxisAlignment:
//                                         MainAxisAlignment.spaceBetween,
//                                     children: [
//                                       Text(
//                                         'Plan Price',
//                                         style: TextStyle(
//                                           fontSize: 16,
//                                           color: PBMCTheme.textSecondary,
//                                         ),
//                                       ),
//                                       Text(
//                                         'PKR $price',
//                                         style: TextStyle(
//                                           fontSize: 16,
//                                           color: PBMCTheme.textPrimary,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                   const Divider(height: 24),
//                                   Row(
//                                     mainAxisAlignment:
//                                         MainAxisAlignment.spaceBetween,
//                                     children: [
//                                       const Text(
//                                         'Total Amount',
//                                         style: TextStyle(
//                                           fontSize: 20,
//                                           fontWeight: FontWeight.bold,
//                                           color: PBMCTheme.accentColor,
//                                         ),
//                                       ),
//                                       Text(
//                                         'PKR $price',
//                                         style: const TextStyle(
//                                           fontSize: 24,
//                                           fontWeight: FontWeight.bold,
//                                           color: PBMCTheme.accentColor,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const SizedBox(height: 24),

//                             // Payment info
//                             Container(
//                               padding: const EdgeInsets.all(16),
//                               decoration: BoxDecoration(
//                                 color: PBMCTheme.primaryColor.withOpacity(0.1),
//                                 borderRadius: BorderRadius.circular(12),
//                                 border: Border.all(
//                                   color: PBMCTheme.primaryColor.withOpacity(
//                                     0.3,
//                                   ),
//                                   width: 1,
//                                 ),
//                               ),
//                               child: Row(
//                                 children: [
//                                   const Icon(
//                                     Iconsax.shield_tick,
//                                     color: PBMCTheme.primaryColor,
//                                     size: 24,
//                                   ),
//                                   const SizedBox(width: 12),
//                                   Expanded(
//                                     child: Text(
//                                       'Secure payment powered by Stripe. Your payment information is encrypted and secure.',
//                                       style: TextStyle(
//                                         fontSize: 13,
//                                         color: PBMCTheme.textSecondary,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),

//                     // Payment button
//                     Container(
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: PBMCTheme.cardColor,
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withOpacity(0.2),
//                             blurRadius: 10,
//                             offset: const Offset(0, -2),
//                           ),
//                         ],
//                       ),
//                       child: SafeArea(
//                         top: false,
//                         child: Container(
//                           decoration: BoxDecoration(
//                             gradient: PBMCTheme.primaryGradient,
//                             borderRadius: BorderRadius.circular(16),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: PBMCTheme.primaryColor.withOpacity(0.4),
//                                 blurRadius: 12,
//                                 offset: const Offset(0, 4),
//                               ),
//                             ],
//                           ),
//                           child: ElevatedButton(
//                             onPressed: _isProcessing ? null : _processPayment,
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Colors.transparent,
//                               shadowColor: Colors.transparent,
//                               minimumSize: const Size(double.infinity, 56),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(16),
//                               ),
//                             ),
//                             child: _isProcessing
//                                 ? const SizedBox(
//                                     height: 24,
//                                     width: 24,
//                                     child: CircularProgressIndicator(
//                                       color: Colors.white,
//                                       strokeWidth: 2,
//                                     ),
//                                   )
//                                 : Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     children: [
//                                       const Icon(
//                                         Iconsax.card,
//                                         color: Colors.white,
//                                         size: 24,
//                                       ),
//                                       const SizedBox(width: 12),
//                                       Text(
//                                         'Pay PKR $price',
//                                         style: const TextStyle(
//                                           color: Colors.white,
//                                           fontWeight: FontWeight.bold,
//                                           fontSize: 18,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildDetailRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             label,
//             style: TextStyle(fontSize: 15, color: PBMCTheme.textSecondary),
//           ),
//           Flexible(
//             child: Text(
//               value,
//               style: TextStyle(
//                 fontSize: 15,
//                 fontWeight: FontWeight.w600,
//                 color: PBMCTheme.textPrimary,
//               ),
//               textAlign: TextAlign.right,
//               maxLines: 2,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/stripe_payment_service.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PaymentConfirmationScreen extends StatefulWidget {
  final Map<String, dynamic> planData;
  final String nutritionistName;

  const PaymentConfirmationScreen({
    super.key,
    required this.planData,
    required this.nutritionistName,
  });

  @override
  State<PaymentConfirmationScreen> createState() =>
      _PaymentConfirmationScreenState();
}

class _PaymentConfirmationScreenState extends State<PaymentConfirmationScreen>
    with SingleTickerProviderStateMixin {
  bool _isProcessing = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String normalizePhoneNumber(String phoneNumber) {
    // Remove all non-digit characters
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

    // Remove leading zeros
    cleaned = cleaned.replaceFirst(RegExp(r'^0+'), '');

    // If it starts with 92 (Pakistan country code), keep it
    // Otherwise, if it starts with 3 (common Pakistani mobile prefix), add 92
    if (cleaned.startsWith('92')) {
      return '+$cleaned';
    } else if (cleaned.startsWith('3')) {
      return '+92$cleaned';
    } else {
      // Default: assume it's already correct or add +92
      return '+92$cleaned';
    }
  }

  Future<void> sendWhatsAppMessage({
    required String phoneNumber,
    required String message,
  }) async {
    try {
      // Twilio WhatsApp API credentials
      const accountSid = 'AC921f054b28bb8fa112d2a81d4449d847';
      const authToken = '6a39c8b24bf1a57a0df1ef799c288117';
      const fromWhatsAppNumber =
          'whatsapp:+14155238886'; // Twilio WhatsApp sandbox number

      log('🔵 Starting WhatsApp message send...');
      log('🔵 Original phone: $phoneNumber');

      // Normalize the phone number to remove duplicates and format correctly
      final cleanNumber = normalizePhoneNumber(phoneNumber);
      final toWhatsAppNumber = 'whatsapp:$cleanNumber';

      log('🔵 Normalized phone: $cleanNumber');
      log('🔵 Formatted To: $toWhatsAppNumber');
      log('🔵 From: $fromWhatsAppNumber');

      // Create authorization header (Basic Auth)
      final credentials = base64Encode(utf8.encode('$accountSid:$authToken'));

      // Twilio API endpoint
      final url = Uri.parse(
        'https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json',
      );

      log('🔵 Sending request to Twilio...');

      // Send WhatsApp message via Twilio API
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': fromWhatsAppNumber,
          'To': toWhatsAppNumber,
          'Body': message,
        },
      );

      log('🔵 Response Status: ${response.statusCode}');
      log('🔵 Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        log('✅ WhatsApp message sent successfully!');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp notification sent!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        log('❌ Failed to send WhatsApp message');
        log('❌ Error response: ${response.body}');

        // Try to parse error message
        try {
          final errorData = jsonDecode(response.body);
          final errorMsg = errorData['message'] ?? 'Unknown error';
          log('❌ Twilio Error: $errorMsg');
        } catch (e) {
          log('❌ Could not parse error');
        }
      }
    } catch (e, stackTrace) {
      log('❌ Exception in sendWhatsAppMessage: $e');
      log('❌ Stack trace: $stackTrace');
    }
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final price = (widget.planData['price'] ?? 0).toDouble();
      final planId = widget.planData['planId'] ?? '';
      final nutritionistId = widget.planData['doctorId'] ?? '';
      final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';

      // Convert PKR to cents (paisa)
      final amountInCents = (price * 100).toInt();

      final success = await StripePaymentService.makePayment(
        context: context,
        amount: amountInCents,
        currency: 'pkr',
        planId: planId,
        nutritionistId: nutritionistId,
        planTitle: planTitle,
        planData: {...widget.planData, 'doctorName': widget.nutritionistName},
      );

      if (success && mounted) {
        // Fetch user's phone number and send WhatsApp notification
        log('🔵 Fetching user phone number...');
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();

            final phoneNumber = userDoc.data()?['phone'] ?? '';

            if (phoneNumber.isNotEmpty) {
              log('🔵 Sending WhatsApp message to: $phoneNumber');
              await sendWhatsAppMessage(
                phoneNumber: phoneNumber,
                message:
                    'Hi, Welcome to PBMC! Thanks for purchasing the Recovery Plan: $planTitle. Your plan is now available.',
              );
            } else {
              log('⚠️ User phone number not found in profile');
            }
          }
        } catch (e) {
          log('❌ Error fetching phone number or sending WhatsApp: $e');
        }

        // Show success dialog
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PBMCTheme.successColor.withOpacity(0.2),
                  border: Border.all(
                    color: PBMCTheme.successColor.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 50,
                  color: PBMCTheme.successColor,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Payment Successful!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.accentColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your recovery plan has been successfully purchased. You can now view it anytime.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    // Go back to purchased plans screen
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.of(context).pop(); // Close payment screen
                    Navigator.of(context).pop(); // Close plans list screen
                  },
                  child: const Text(
                    'View My Plans',
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = (widget.planData['price'] ?? 0).toDouble();
    final planTitle = widget.planData['planTitle'] ?? 'Recovery Plan';
    final fileName = widget.planData['fileName'] ?? 'N/A';
    final fileSize = ((widget.planData['fileSize'] ?? 0) / 1024)
        .toStringAsFixed(2);

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Confirm Payment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Payment info card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    PBMCTheme.primaryColor.withOpacity(0.9),
                                    PBMCTheme.secondaryColor.withOpacity(0.9),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: PBMCTheme.primaryColor.withOpacity(
                                      0.3,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Iconsax.document_text,
                                    size: 60,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    planTitle,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'By ${widget.nutritionistName}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white.withOpacity(0.9),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Plan details card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: PBMCTheme.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: PBMCTheme.dividerColor,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Plan Details',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: PBMCTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildDetailRow('File Name', fileName),
                                  _buildDetailRow('File Size', '$fileSize KB'),
                                  _buildDetailRow(
                                    'Nutritionist',
                                    widget.nutritionistName,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Payment summary card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: PBMCTheme.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: PBMCTheme.accentColor.withOpacity(0.3),
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment Summary',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: PBMCTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Plan Price',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: PBMCTheme.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        'PKR $price',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: PBMCTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total Amount',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: PBMCTheme.accentColor,
                                        ),
                                      ),
                                      Text(
                                        'PKR $price',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: PBMCTheme.accentColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Payment info
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: PBMCTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: PBMCTheme.primaryColor.withOpacity(
                                    0.3,
                                  ),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Iconsax.shield_tick,
                                    color: PBMCTheme.primaryColor,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Secure payment powered by Stripe. Your payment information is encrypted and secure.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: PBMCTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Payment button
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: PBMCTheme.cardColor,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        top: false,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: PBMCTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: PBMCTheme.primaryColor.withOpacity(0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _processPayment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Iconsax.card,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Pay PKR $price',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 15, color: PBMCTheme.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.textPrimary,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
