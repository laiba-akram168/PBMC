import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/AppointmentScreen.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class PaymentScreen extends StatefulWidget {
  final String doctorId;
  final String motherId;
  final String method;
  final String day;
  final String timeSlot;
  final int doctorFee;
  final Map<String, dynamic> bookingData;
  final File? prescriptionFile;

  const PaymentScreen({
    super.key,
    required this.doctorId,
    required this.motherId,
    required this.method,
    required this.day,
    required this.timeSlot,
    required this.doctorFee,
    required this.bookingData,
    this.prescriptionFile,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String? _selectedPayment;
  bool _isProcessing = false;

  final int _serviceFee = 500;
  int get _totalAmount => widget.doctorFee + _serviceFee;

  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'name': 'JazzCash',
      'value': 'JazzCash',
      'icon': Icons.phone_android,
      'color': const Color(0xFFF05A28),
    },
    {
      'name': 'EasyPaisa',
      'value': 'EasyPaisa',
      'icon': Icons.phone_iphone,
      'color': const Color(0xFF00AEF0),
    },
    {
      'name': 'SadaPay',
      'value': 'SadaPay',
      'icon': Icons.credit_card,
      'color': const Color(0xFF6C63FF),
    },
    {
      'name': 'Bank Transfer',
      'value': 'Bank',
      'icon': Icons.account_balance,
      'color': const Color(0xFF3A7D44),
    },
  ];

  Future<void> _confirmPayment() async {
    if (_selectedPayment == null) return;

    setState(() => _isProcessing = true);

    try {
      _showSuccess();
    } catch (e) {
      _showError('An error occurred. Try again later.');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Success!"),
        content: const Text("Appointment booked successfully."),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => AppointmentScreen(motherId: widget.motherId)),
              );
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: PBMCTheme.errorColor,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: Text(
          "Payment Method",
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: PBMCTheme.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              "SELECT PAYMENT METHOD",
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            ..._paymentMethods.map((method) => _buildPaymentMethodCard(method)).toList(),
            const SizedBox(height: 32),
            _buildDetailRow("Total Amount", "PKR $_totalAmount"),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing || _selectedPayment == null
                    ? null
                    : _confirmPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("CONFIRM PAYMENT"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCard(Map<String, dynamic> method) {
    final isSelected = _selectedPayment == method['value'];
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? PBMCTheme.primaryColor : Colors.transparent,
          width: 1.5,
        ),
      ),
      color: isSelected
          ? PBMCTheme.primaryColor.withOpacity(0.2)
          : PBMCTheme.cardColor.withOpacity(0.7),
      child: InkWell(
        onTap: () => setState(() => _selectedPayment = method['value']),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(method['icon'], color: method['color']),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  method['name'],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
              ),
              Radio<String>(
                value: method['value'],
                groupValue: _selectedPayment,
                onChanged: (val) => setState(() => _selectedPayment = val),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 16,
            )),
        Text(value,
            style: TextStyle(
              color: PBMCTheme.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            )),
      ],
    );
  }
}
