import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class AppointmentScheduleScreen extends StatefulWidget {
  const AppointmentScheduleScreen({super.key});

  @override
  State<AppointmentScheduleScreen> createState() => _AppointmentScheduleScreenState();
}

class _AppointmentScheduleScreenState extends State<AppointmentScheduleScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _showCalendar = true;

  final Map<DateTime, List<Appointment>> _appointments = {
    DateTime.now(): [
      Appointment(
        id: '1',
        motherName: 'Ayesha Khan',
        time: DateTime.now().copyWith(hour: 10, minute: 0),
        mode: 'Video Call',
        method: 'CBT',
        status: 'upcoming',
      ),
      Appointment(
        id: '2',
        motherName: 'Fatima Ahmed',
        time: DateTime.now().copyWith(hour: 14, minute: 30),
        mode: 'In-Person',
        method: 'Psychodynamic',
        status: 'upcoming',
      ),
    ],
    DateTime.now().add(const Duration(days: 1)): [
      Appointment(
        id: '3',
        motherName: 'Sana Malik',
        time: DateTime.now().add(const Duration(days: 1)).copyWith(hour: 11, minute: 0),
        mode: 'Video Call',
        method: 'DBT',
        status: 'upcoming',
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final appointments = _selectedDay != null
        ? _appointments[_selectedDay] ?? []
        : _appointments[_focusedDay] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment Schedule', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_showCalendar ? Icons.list : Icons.calendar_today),
            onPressed: () => setState(() => _showCalendar = !_showCalendar),
          ),
        ],
      ),
        body: PBMCTheme.buildBackground(
          child: Column(
            children: [
              if (_showCalendar) ...[
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: TableCalendar(
                firstDay: DateTime.now().subtract(const Duration(days: 365)),
                lastDay: DateTime.now().add(const Duration(days: 365)),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onFormatChanged: (format) {
                  setState(() => _calendarFormat = format);
                },
                onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                eventLoader: (day) => _appointments[day] ?? [],
                calendarStyle: CalendarStyle(
                  selectedDecoration: BoxDecoration(
                    color: PBMCTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: BoxDecoration(
                    color: PBMCTheme.accentColor,
                    shape: BoxShape.circle,
                  ),
                  outsideDaysVisible: false,
                ),
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: _buildAppointmentList(appointments),
          ),
        ],
      ),
    )
    );
  }

  Widget _buildAppointmentList(List<Appointment> appointments) {
    if (appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today,
              size: 48,
              color: PBMCTheme.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No appointments scheduled',
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    // Sort appointments by time
    appointments.sort((a, b) => a.time.compareTo(b.time));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final appointment = appointments[index];
        return _buildAppointmentCard(appointment);
      },
    );
  }

  Widget _buildAppointmentCard(Appointment appointment) {
    final timeFormat = DateFormat.jm();
    final statusColor = _getStatusColor(appointment.status);
    final isToday = isSameDay(appointment.time, DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: isToday ? PBMCTheme.primaryColor.withOpacity(0.05) : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showAppointmentDetails(appointment),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    appointment.motherName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      appointment.status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                timeFormat.format(appointment.time),
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    appointment.mode == 'Video Call' ? Icons.videocam : Icons.person,
                    size: 16,
                    color: PBMCTheme.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    appointment.mode,
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.psychology,
                    size: 16,
                    color: PBMCTheme.accentColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    appointment.method,
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (appointment.status == 'upcoming' && isToday)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _startSession(appointment),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Start Session'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return PBMCTheme.successColor;
      case 'upcoming':
        return PBMCTheme.primaryColor;
      case 'canceled':
        return PBMCTheme.errorColor;
      case 'missed':
        return PBMCTheme.warningColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  void _showAppointmentDetails(Appointment appointment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Appointment Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Mother', appointment.motherName),
              _buildDetailRow('Date', DateFormat.yMMMd().format(appointment.time)),
              _buildDetailRow('Time', DateFormat.jm().format(appointment.time)),
              _buildDetailRow('Mode', appointment.mode),
              _buildDetailRow('Method', appointment.method),
              _buildDetailRow('Status', appointment.status.toUpperCase()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (appointment.status == 'upcoming')
            TextButton(
              onPressed: () {
                _cancelAppointment(appointment.id);
                Navigator.pop(context);
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: PBMCTheme.errorColor),
              ),
            ),
          if (appointment.status == 'upcoming' && isSameDay(appointment.time, DateTime.now()))
            ElevatedButton(
              onPressed: () {
                _startSession(appointment);
                Navigator.pop(context);
              },
              child: const Text('Start Session'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  void _startSession(Appointment appointment) {
    Navigator.pushNamed(
      context,
      '/live-session',
      arguments: {
        'appointmentId': appointment.id,
        'motherName': appointment.motherName,
        'mode': appointment.mode,
      },
    );
    // Implement session start logic
  }

  void _cancelAppointment(String id) {
    // Implement cancellation logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Appointment canceled'),
        backgroundColor: PBMCTheme.errorColor,
      ),
    );
  }
}

class Appointment {
  final String id;
  final String motherName;
  final DateTime time;
  final String mode;
  final String method;
  String status;

  Appointment({
    required this.id,
    required this.motherName,
    required this.time,
    required this.mode,
    required this.method,
    required this.status,
  });
}