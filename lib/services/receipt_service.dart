import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptService {
  /// Generate and download appointment payment receipt
  static Future<String?> generateAppointmentReceipt({
    required String appointmentId,
    required String doctorName,
    required String motherName,
    required String slotLabel,
    required String method,
    required double fee,
    required DateTime paymentDate,
  }) async {
    try {
      // Create PDF document
      final pdf = pw.Document();

      // Load logo (optional - you can add your logo to assets)
      // final logoImage = await rootBundle.load('assets/logo.png');
      // final logo = pw.MemoryImage(logoImage.buffer.asUint8List());

      // Generate receipt content
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.purple200,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'PBMC',
                            style: pw.TextStyle(
                              fontSize: 28,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.purple900,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'Pregnancy & Postpartum Mental Care',
                            style: const pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.purple800,
                            ),
                          ),
                        ],
                      ),
                      pw.Text(
                        'RECEIPT',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.purple900,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 30),

                // Receipt Details
                pw.Text(
                  'Payment Receipt',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),

                // Appointment ID & Date
                _buildReceiptRow(
                  'Receipt Date:',
                  DateFormat('MMM dd, yyyy hh:mm a').format(paymentDate),
                ),
                _buildReceiptRow('Appointment ID:', appointmentId),
                pw.Divider(thickness: 1),

                pw.SizedBox(height: 20),

                // Patient & Doctor Details
                pw.Text(
                  'Appointment Details',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                _buildReceiptRow('Patient Name:', motherName),
                _buildReceiptRow('Doctor Name:', doctorName),
                _buildReceiptRow('Appointment Date/Time:', slotLabel),
                _buildReceiptRow('Session Type:', method),

                pw.SizedBox(height: 30),

                // Payment Summary
                pw.Container(
                  padding: const pw.EdgeInsets.all(15),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Payment Summary',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      _buildReceiptRow(
                        'Consultation Fee:',
                        'Rs ${fee.toStringAsFixed(0)}',
                      ),
                      pw.Divider(thickness: 1),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Total Amount Paid:',
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'Rs ${fee.toStringAsFixed(0)}',
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.green700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 30),

                // Payment Method
                _buildReceiptRow('Payment Method:', 'Stripe (Card Payment)'),
                _buildReceiptRow('Payment Status:', 'Paid ✓'),

                pw.Spacer(),

                // Footer
                pw.Divider(thickness: 1),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Text(
                    'Thank you for choosing PBMC!',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'For any queries, please contact support@pbmc.com',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey600,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

      // Generate PDF bytes
      final Uint8List pdfBytes = await pdf.save();

      // Save to device with file_saver
      final fileName =
          'PBMC_Receipt_${appointmentId.substring(0, 8)}_${DateFormat('yyyyMMdd').format(paymentDate)}.pdf';

      if (Platform.isAndroid || Platform.isIOS) {
        // For mobile, use file_saver
        final path = await FileSaver.instance.saveFile(
          name: fileName,
          bytes: pdfBytes,
          mimeType: MimeType.pdf,
        );
        return path;
      } else {
        // For web/desktop, use printing package
        await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
        return fileName;
      }
    } catch (e) {
      print('❌ Error generating receipt: $e');
      return null;
    }
  }

  /// Helper to build a row in the receipt
  static pw.Widget _buildReceiptRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// Generate marketplace order receipt
  static Future<String?> generateMarketplaceReceipt({
    required String orderId,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required List<Map<String, dynamic>> products,
    required double subtotal,
    required double tax,
    required double shipping,
    required double discount,
    required double total,
    required String paymentMethod,
    required String paymentStatus,
    required String orderStatus,
    required DateTime orderDate,
    required Map<String, dynamic> shippingAddress,
  }) async {
    try {
      // Create PDF document
      final pdf = pw.Document();

      // Generate receipt content
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.purple200,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'PBMC',
                            style: pw.TextStyle(
                              fontSize: 28,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.purple900,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'Postpartum & Birth Management Care',
                            style: const pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.purple800,
                            ),
                          ),
                        ],
                      ),
                      pw.Text(
                        'ORDER RECEIPT',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.purple900,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 30),

                // Order Details
                pw.Text(
                  'Order Information',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 15),

                _buildReceiptRow(
                  'Order ID:',
                  orderId,
                ),
                _buildReceiptRow(
                  'Order Date:',
                  DateFormat('MMM dd, yyyy hh:mm a').format(orderDate),
                ),
                _buildReceiptRow(
                  'Order Status:',
                  orderStatus.toUpperCase(),
                ),
                pw.Divider(thickness: 1),

                pw.SizedBox(height: 20),

                // Customer Details
                pw.Text(
                  'Customer Information',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                _buildReceiptRow('Customer Name:', customerName),
                _buildReceiptRow('Email:', customerEmail),
                _buildReceiptRow('Phone:', customerPhone),

                pw.SizedBox(height: 20),

                // Shipping Address
                pw.Text(
                  'Shipping Address',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                _buildReceiptRow('Name:', shippingAddress['fullName'] ?? ''),
                _buildReceiptRow('Phone:', shippingAddress['phone'] ?? ''),
                pw.Text(
                  '${shippingAddress['addressLine1'] ?? ''}\n'
                  '${shippingAddress['addressLine2'] ?? ''}\n'
                  '${shippingAddress['city'] ?? ''}, ${shippingAddress['state'] ?? ''} ${shippingAddress['postalCode'] ?? ''}\n'
                  '${shippingAddress['country'] ?? ''}',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey800,
                  ),
                ),

                pw.SizedBox(height: 25),

                // Products Table
                pw.Text(
                  'Order Items',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),

                // Table header
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.purple100,
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          'Product',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'Qty',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'Price',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          textAlign: pw.TextAlign.right,
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'Total',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          textAlign: pw.TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 5),

                // Product rows
                ...products.map((product) {
                  return pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(color: PdfColors.grey300),
                      ),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          flex: 3,
                          child: pw.Text(
                            product['productName'] ?? '',
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            '${product['quantity']}',
                            textAlign: pw.TextAlign.center,
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            'Rs ${(product['price'] ?? 0).toStringAsFixed(0)}',
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            'Rs ${(product['total'] ?? 0).toStringAsFixed(0)}',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),

                pw.SizedBox(height: 20),

                // Payment Summary
                pw.Container(
                  padding: const pw.EdgeInsets.all(15),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Payment Summary',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      _buildReceiptRow(
                        'Subtotal:',
                        'Rs ${subtotal.toStringAsFixed(0)}',
                      ),
                      _buildReceiptRow(
                        'Tax (8%):',
                        'Rs ${tax.toStringAsFixed(0)}',
                      ),
                      _buildReceiptRow(
                        'Shipping:',
                        'Rs ${shipping.toStringAsFixed(0)}',
                      ),
                      if (discount > 0)
                        _buildReceiptRow(
                          'Discount:',
                          '- Rs ${discount.toStringAsFixed(0)}',
                        ),
                      pw.Divider(thickness: 1),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Total Amount:',
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'Rs ${total.toStringAsFixed(0)}',
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.green700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 20),

                // Payment Information
                _buildReceiptRow('Payment Method:', paymentMethod),
                _buildReceiptRow('Payment Status:', paymentStatus.toUpperCase()),

                pw.Spacer(),

                // Footer
                pw.Divider(thickness: 1),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Text(
                    'Thank you for shopping with PBMC!',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'For support, contact: support@pbmc.com | +92-XXX-XXXXXXX',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey600,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

      // Generate PDF bytes
      final Uint8List pdfBytes = await pdf.save();

      // Save to device with file_saver
      final fileName =
          'PBMC_Order_Receipt_${orderId}_${DateFormat('yyyyMMdd').format(orderDate)}.pdf';

      if (Platform.isAndroid || Platform.isIOS) {
        // For mobile, use file_saver
        final path = await FileSaver.instance.saveFile(
          name: fileName,
          bytes: pdfBytes,
          mimeType: MimeType.pdf,
        );
        return path;
      } else {
        // For web/desktop, use printing package
        await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
        return fileName;
      }
    } catch (e) {
      print('❌ Error generating marketplace receipt: $e');
      return null;
    }
  }

  /// Generate receipt from Firestore appointment data
  static Future<String?> generateReceiptFromAppointment(
    String appointmentId,
  ) async {
    try {
      final appointmentDoc = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .get();

      if (!appointmentDoc.exists) {
        print('❌ Appointment not found');
        return null;
      }

      final data = appointmentDoc.data()!;
      final paymentSnapshot = await appointmentDoc.reference
          .collection('payments')
          .where('status', isEqualTo: 'succeeded')
          .limit(1)
          .get();

      if (paymentSnapshot.docs.isEmpty) {
        print('❌ No payment found for this appointment');
        return null;
      }

      final paymentData = paymentSnapshot.docs.first.data();
      final paymentDate =
          (paymentData['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

      return await generateAppointmentReceipt(
        appointmentId: appointmentId,
        doctorName: data['doctorName'] ?? 'N/A',
        motherName: data['motherName'] ?? 'N/A',
        slotLabel: data['slotLabel'] ?? 'N/A',
        method: data['method'] ?? 'N/A',
        fee: (data['fee'] ?? 0).toDouble(),
        paymentDate: paymentDate,
      );
    } catch (e) {
      print('❌ Error generating receipt from appointment: $e');
      return null;
    }
  }
}
