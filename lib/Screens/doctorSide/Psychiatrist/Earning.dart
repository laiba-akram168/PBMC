import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';

class PsychiatristEarningsScreen extends StatefulWidget {
  const PsychiatristEarningsScreen({super.key});

  @override
  State<PsychiatristEarningsScreen> createState() => _PsychiatristEarningsScreenState();
}

class _PsychiatristEarningsScreenState extends State<PsychiatristEarningsScreen> {
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  String _selectedPaymentMethod = 'All';
  String _selectedStatus = 'All';

  final List<Map<String, dynamic>> _earningsData = [
    {
      'date': DateTime.now().subtract(const Duration(days: 2)),
      'amount': 1500,
      'patient': 'Sarah Johnson',
      'duration': 45,
      'paymentMethod': 'Credit Card',
      'status': 'Completed'
    },
    // Add more sample data...
  ];

  // Move filteredData and totalEarnings to class level
  late List<Map<String, dynamic>> filteredData;
  late double totalEarnings;

  @override
  void initState() {
    super.initState();
    // Initialize the filtered data
    filteredData = _filterData();
    totalEarnings = _calculateTotalEarnings(filteredData);
  }

  List<Map<String, dynamic>> _filterData() {
    return _earningsData.where((session) {
      final dateMatch = session['date'].isAfter(_selectedDateRange.start) &&
          session['date'].isBefore(_selectedDateRange.end);
      final paymentMatch = _selectedPaymentMethod == 'All' ||
          session['paymentMethod'] == _selectedPaymentMethod;
      final statusMatch = _selectedStatus == 'All' ||
          session['status'] == _selectedStatus;
      return dateMatch && paymentMatch && statusMatch;
    }).toList();
  }

  double _calculateTotalEarnings(List<Map<String, dynamic>> data) {
    return data.fold(0.0, (sum, session) => sum + session['amount']);
  }

  @override
  Widget build(BuildContext context) {
    // Update filtered data whenever build is called
    filteredData = _filterData();
    totalEarnings = _calculateTotalEarnings(filteredData);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _generatePdfReport,
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Filters Row
            _buildFiltersRow(),
            const SizedBox(height: 20),

            // Summary Cards
            _buildSummaryCards(),
            const SizedBox(height: 20),

            // Earnings Chart
                Expanded(
                  child: SfCartesianChart(
                    primaryXAxis: CategoryAxis(),
                    series: <CartesianSeries<Map<String, dynamic>, String>>[ // Changed to CartesianSeries
                      ColumnSeries<Map<String, dynamic>, String>(
                        dataSource: _groupByMonth(filteredData),
                        xValueMapper: (data, _) => data['month'],
                        yValueMapper: (data, _) => data['amount'],
                        color: PBMCTheme.primaryColor,
                      )
                    ],
                  ),
                ),
            const SizedBox(height: 20),

            // Sessions List
            const Text('Session Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView.builder(
                itemCount: filteredData.length,
                itemBuilder: (context, index) => _buildSessionCard(filteredData[index]),
              ),
            ),
          ],
        ),
      ),
    )
    );
  }

  Widget _buildFiltersRow() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: _selectDateRange,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(DateFormat('MMM dd, yyyy').format(_selectedDateRange.start)),
                  const Text(' to '),
                  Text(DateFormat('MMM dd, yyyy').format(_selectedDateRange.end)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _selectedPaymentMethod,
            items: ['All', 'Credit Card', 'Bank Transfer', 'Cash']
                .map((method) => DropdownMenuItem(
              value: method,
              child: Text(method),
            ))
                .toList(),
            onChanged: (value) => setState(() => _selectedPaymentMethod = value!),
            decoration: const InputDecoration(
              labelText: 'Payment Method',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _selectedStatus,
            items: ['All', 'Completed', 'Pending', 'Cancelled']
                .map((status) => DropdownMenuItem(
              value: status,
              child: Text(status),
            ))
                .toList(),
            onChanged: (value) => setState(() => _selectedStatus = value!),
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard('Total Earnings', '\$${totalEarnings.toStringAsFixed(2)}', Icons.attach_money),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard('Sessions', filteredData.length.toString(), Icons.event_note),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard('Avg. per Session', '\$${(totalEarnings / (filteredData.isEmpty ? 1 : filteredData.length)).toStringAsFixed(2)}', Icons.trending_up),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Icon(icon, size: 30, color: PBMCTheme.primaryColor),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(session['patient']),
        subtitle: Text(DateFormat('MMM dd, yyyy - HH:mm').format(session['date'])),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('\$${session['amount']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${session['duration']} min', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  List<Map<String, dynamic>> _groupByMonth(List<Map<String, dynamic>> data) {
    final Map<String, double> monthlyData = {};

    for (var session in data) {
      final month = DateFormat('MMM yyyy').format(session['date']);
      monthlyData[month] = (monthlyData[month] ?? 0) + session['amount'];
    }

    return monthlyData.entries
        .map((e) => {'month': e.key, 'amount': e.value})
        .toList();
  }

  Future<void> _generatePdfReport() async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(level: 0, text: 'Earnings Report'),
              pw.Text('Date Range: ${DateFormat('MMM dd, yyyy').format(_selectedDateRange.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange.end)}'),
              pw.Text('Total Earnings: \$${totalEarnings.toStringAsFixed(2)}'),
              pw.Text('Number of Sessions: ${filteredData.length}'),
              pw.SizedBox(height: 20),
              pw.Table.fromTextArray(
                context: context,
                data: [
                  ['Date', 'Patient', 'Duration', 'Amount', 'Payment Method'],
                  ...filteredData.map((session) => [
                    DateFormat('MMM dd, yyyy').format(session['date']),
                    session['patient'],
                    '${session['duration']} min',
                    '\$${session['amount']}',
                    session['paymentMethod'],
                  ]),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }
}