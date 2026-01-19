import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class DoctorEarningScreen extends StatefulWidget {
  final String doctorId;

  const DoctorEarningScreen({super.key, required this.doctorId});

  @override
  State<DoctorEarningScreen> createState() => _DoctorEarningScreenState();
}

class _DoctorEarningScreenState extends State<DoctorEarningScreen> {
  List<Map<String, dynamic>> _transactions = [];
  double _totalEarnings = 0.0;
  DateTime _selectedMonth = DateTime.now();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);

    try {
      final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final end = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);

      final snapshot = await FirebaseFirestore.instance
          .collection('doctor_earnings')
          .doc(widget.doctorId)
          .collection('transactions')
          .where('status', isEqualTo: 'completed')
          .get();

      final data = snapshot.docs.map((doc) => doc.data()).toList();
      final parsed = data.cast<Map<String, dynamic>>();

      final total = parsed.fold<double>(
          0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

      setState(() {
        _transactions = parsed;
        _totalEarnings = total;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading earnings: $e");
      setState(() => _isLoading = false);
    }
  }

  List<BarChartGroupData> _generateBarChart() {
    Map<int, double> dayTotals = {};

    for (var item in _transactions) {
      final date = item['timestamp'].toDate();
      final day = date.day;
      final amount = (item['amount'] as num).toDouble();

      dayTotals[day] = (dayTotals[day] ?? 0) + amount;
    }

    return List.generate(31, (index) {
      final day = index + 1;
      final amount = dayTotals[day] ?? 0.0;
      return BarChartGroupData(
        x: day,
        barRods: [
          BarChartRodData(
            toY: amount,
            color: PBMCTheme.motherPrimary,
            width: 12,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });
  }

  Widget _buildMonthSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left, color: PBMCTheme.motherPrimary),
            onPressed: () {
              setState(() => _selectedMonth = DateTime(
                  _selectedMonth.year, _selectedMonth.month - 1));
              _loadTransactions();
            },
          ),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedMonth,
                firstDate: DateTime(2023),
                lastDate: DateTime.now(),
                helpText: "Select Month",
                initialDatePickerMode: DatePickerMode.year,
              );
              if (picked != null) {
                setState(() => _selectedMonth = DateTime(picked.year, picked.month));
                _loadTransactions();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: PBMCTheme.motherDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: PBMCTheme.motherPrimary.withOpacity(0.3)),
              ),
              child: Text(
                DateFormat.yMMMM().format(_selectedMonth),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.motherPrimary,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.chevron_right, color: PBMCTheme.motherPrimary),
            onPressed: _selectedMonth.isBefore(DateTime(DateTime.now().year, DateTime.now().month))
                ? () {
              setState(() => _selectedMonth = DateTime(
                  _selectedMonth.year, _selectedMonth.month + 1));
              _loadTransactions();
            }
                : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'ur_PK',
      symbol: '₨',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Earnings Summary',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
        body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _isLoading
          ? Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(PBMCTheme.motherPrimary),
        ),
      )
          : Column(
        children: [
          _buildMonthSelector(),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PBMCTheme.motherDark,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  "Monthly Earnings",
                  style: TextStyle(
                    color: PBMCTheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  currencyFormat.format(_totalEarnings),
                  style: TextStyle(
                    color: PBMCTheme.motherPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (_transactions.isNotEmpty) ...[
            SizedBox(
              height: 220,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BarChart(
                  BarChartData(
                    barGroups: _generateBarChart(),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(show: false),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 5,
                          getTitlesWidget: (value, _) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              "${value.toInt()}",
                              style: TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: _totalEarnings > 0 ? _totalEarnings / 5 : 1000,
                          reservedSize: 40,
                          getTitlesWidget: (value, _) => Text(
                            "₨${value.toInt()}",
                            style: TextStyle(
                              color: PBMCTheme.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                      rightTitles: AxisTitles(),
                      topTitles: AxisTitles(),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => PBMCTheme.motherDark, // Replace tooltipBgColor with this
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            "₨${rod.toY.toInt()}",
                            const TextStyle(color: Colors.white),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    "Transaction History",
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "${_transactions.length} transactions",
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
          Expanded(
            child: _transactions.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.money_off,
                    size: 48,
                    color: PBMCTheme.textSecondary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No earnings for this month",
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, left: 16, right: 16, bottom: 16),
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final item = _transactions[index];
                final date = DateFormat('MMM dd, yyyy - hh:mm a')
                    .format(item['timestamp'].toDate());

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  color: PBMCTheme.motherDark,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PBMCTheme.motherPrimary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.monetization_on,
                        color: PBMCTheme.motherPrimary,
                      ),
                    ),
                    title: Text(
                      currencyFormat.format(item['amount']),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      date,
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: PBMCTheme.textSecondary.withOpacity(0.5),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    )
    );
  }
}