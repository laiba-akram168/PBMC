import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class AppointmentScreen extends StatefulWidget {
  final String motherId;
  const AppointmentScreen({super.key, required this.motherId});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  List appointments = [];
  List filteredAppointments = [];
  bool isLoading = true;
  bool _hasError = false;
  String _selectedFilter = 'upcoming'; // 'upcoming', 'completed', 'cancelled'

  String get apiBaseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    return 'http://192.168.1.6:5000';
  }

  @override
  void initState() {
    super.initState();
    fetchAppointments();
  }

  Future<void> fetchAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final url = Uri.parse("$apiBaseUrl/api/therapy/mother/${widget.motherId}");

    try {
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          appointments = data;
          _filterAppointments();
          isLoading = false;
        });
      } else {
        setState(() {
          _hasError = true;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        isLoading = false;
      });
      debugPrint("Error fetching appointments: $e");
    }
  }

  void _filterAppointments() {
    setState(() {
      filteredAppointments = appointments.where((appt) {
        final status = (appt['computedSessionStatus']?.toString() ?? 'upcoming').toLowerCase();

        if (_selectedFilter == 'upcoming') {
          return status == 'upcoming';
        } else if (_selectedFilter == 'completed') {
          return status == 'completed';
        } else if (_selectedFilter == 'cancelled') {
          return appt['sessionStatus']?.toLowerCase() == 'cancelled';
        }
        return true;
      }).toList();
    });
  }

  Future<void> _refreshAppointments() async {
    setState(() {
      isLoading = true;
      _hasError = false;
    });
    await fetchAppointments();
  }

  void _joinSession(String method, String? link) async {
    if (link == null || link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Meeting link not available"),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
      return;
    }

    if (await canLaunchUrl(Uri.parse(link))) {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Could not open $method link"),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  Widget _buildStatusIndicator(String sessionStatus, String computedStatus) {
    Color indicatorColor;
    String statusText;

    // Priority: Cancelled > Completed > Confirmed > Pending
    if (sessionStatus == 'cancelled') {
      indicatorColor = PBMCTheme.errorColor;
      statusText = 'Cancelled';
    } else if (computedStatus == 'completed') {
      indicatorColor = PBMCTheme.textSecondary;
      statusText = 'Completed';
    } else if (sessionStatus == 'confirmed') {
      indicatorColor = PBMCTheme.successColor;
      statusText = 'Confirmed';
    } else {
      indicatorColor = PBMCTheme.warningColor;
      statusText = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: indicatorColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: indicatorColor.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: indicatorColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            statusText,
            style: TextStyle(
              color: indicatorColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('Upcoming', 'upcoming'),
            const SizedBox(width: 8),
            _buildFilterChip('Completed', 'completed'),
            const SizedBox(width: 8),
            _buildFilterChip('Cancelled', 'cancelled'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
          _filterAppointments();
        });
      },
      selectedColor: PBMCTheme.primaryColor,
      labelStyle: TextStyle(
        color: _selectedFilter == value ? Colors.white : PBMCTheme.textPrimary,
      ),
      backgroundColor: PBMCTheme.cardColor,
    );
  }

  Widget _buildAppointmentCard(Map appt) {
    final String dateStr = appt['date'] ?? '';
    final DateTime? date = dateStr.isNotEmpty ? DateTime.tryParse(dateStr) : null;
    final String formattedDate = date != null
        ? DateFormat('MMM d, yyyy').format(date)
        : 'Date not specified';

    final String sessionStatus = (appt['sessionStatus']?.toString() ?? 'pending').toLowerCase();
    final String computedStatus = (appt['computedSessionStatus']?.toString() ?? 'upcoming').toLowerCase();
    final bool isConfirmed = sessionStatus == 'confirmed';

    final String doctorName = appt['doctorName'] ?? 'Doctor';
    final String specialization = appt['doctorSpecialization'] ?? 'Specialization not specified';
    final String mode = (appt['mode']?.toString() ?? 'audio').toLowerCase();
    final String timeSlot = appt['timeSlot'] ?? appt['selectedTime'] ?? 'Time not specified';
    final String? profileImageUrl = appt['profileImageUrl'];
    final String? meetingLink = appt['meetingLink'];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      elevation: 2,
      color: PBMCTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: PBMCTheme.primaryColor.withOpacity(0.1), width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showAppointmentDetails(appt),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatusIndicator(sessionStatus, computedStatus),
                  if (isConfirmed && computedStatus == 'upcoming')
                    ElevatedButton(
                      onPressed: () => _joinSession(mode, meetingLink),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            mode.contains('video') ? Icons.videocam_rounded : Icons.phone_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text('Join Now'),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PBMCTheme.primaryColor.withOpacity(0.2),
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: profileImageUrl != null
                          ? Image.network(
                        profileImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(Icons.person, color: PBMCTheme.accentColor),
                      )
                          : Icon(Icons.person, size: 30, color: PBMCTheme.accentColor),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctorName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          specialization,
                          style: TextStyle(
                            color: PBMCTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildHorizontalDetailItem(
                      icon: Icons.calendar_today,
                      label: 'Date',
                      value: formattedDate,
                    ),
                    _buildHorizontalDetailItem(
                      icon: Icons.access_time,
                      label: 'Time',
                      value: timeSlot,
                    ),
                    _buildHorizontalDetailItem(
                      icon: mode.contains('video') ? Icons.videocam_rounded : Icons.phone_rounded,
                      label: 'Mode',
                      value: mode[0].toUpperCase() + mode.substring(1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalDetailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: PBMCTheme.secondaryColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _showAppointmentDetails(Map appt) {
    final String dateStr = appt['date'] ?? '';
    final DateTime? date = dateStr.isNotEmpty ? DateTime.tryParse(dateStr) : null;
    final String formattedDate = date != null
        ? DateFormat('EEEE, MMMM d, y').format(date)
        : 'Date not specified';

    final String timeSlot = appt['timeSlot'] ?? appt['selectedTime'] ?? 'Time not specified';
    final String mode = appt['mode']?.toLowerCase() ?? '';
    final String doctorName = appt['doctorName'] ?? 'Doctor';
    final String specialization = appt['doctorSpecialization'] ?? 'Specialization not specified';
    final String? notes = appt['notes'];
    final String sessionStatus = appt['sessionStatus']?.toLowerCase() ?? 'pending';
    final String computedStatus = appt['computedSessionStatus']?.toLowerCase() ?? 'upcoming';
    final bool isConfirmed = sessionStatus == 'confirmed';
    final String? profileImageUrl = appt['profileImageUrl'];

    showModalBottomSheet(
      context: context,
      backgroundColor: PBMCTheme.cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PBMCTheme.textSecondary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Doctor Profile Section
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: PBMCTheme.primaryColor,
                        backgroundImage: profileImageUrl != null
                            ? NetworkImage(profileImageUrl)
                            : const AssetImage('assets/default_doctor.png') as ImageProvider,
                        child: profileImageUrl == null
                            ? const Icon(Icons.person, size: 36, color: PBMCTheme.accentColor)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doctorName,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: PBMCTheme.textPrimary,
                              ),
                            ),
                            Text(
                              specialization,
                              style: const TextStyle(
                                color: PBMCTheme.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusIndicator(sessionStatus, computedStatus),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Appointment Details Section
                  const Text(
                    'APPOINTMENT DETAILS',
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.calendar_today, 'Date', formattedDate),
                  _buildDetailItem(Icons.access_time, 'Time', timeSlot),
                  _buildDetailItem(
                    mode.contains('video') ? Icons.videocam_rounded : Icons.phone_rounded,
                    'Mode',
                    mode.isEmpty
                        ? 'Not specified'
                        : '${mode[0].toUpperCase()}${mode.substring(1)} Consultation',
                  ),

                  // Notes Section
                  if (notes?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'NOTES',
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: PBMCTheme.cardColor.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        notes!,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Join Session Button
                  if (isConfirmed && _selectedFilter == 'upcoming')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.video_call),
                        label: const Text('Join Session Now'),
                        onPressed: () {
                          Navigator.pop(context);
                          _joinSession(mode, appt['meetingLink']);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.primaryColor,
                          foregroundColor: PBMCTheme.accentColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: PBMCTheme.secondaryColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: PBMCTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: PBMCTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    String message;
    String icon;

    switch (_selectedFilter) {
      case 'upcoming':
        message = 'You don\'t have any upcoming appointments scheduled yet.';
        icon = '⏳';
        break;
      case 'completed':
        message = 'No completed appointments found.';
        icon = '✅';
        break;
      case 'cancelled':
        message = 'No cancelled appointments found.';
        icon = '❌';
        break;
      default:
        message = 'You don\'t have any appointments scheduled yet.';
        icon = '📅';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 60),
          ),
          const SizedBox(height: 24),
          Text(
            _selectedFilter == 'upcoming'
                ? 'No Upcoming Appointments'
                : _selectedFilter == 'completed'
                ? 'No Completed Appointments'
                : 'No Cancelled Appointments',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _refreshAppointments,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              foregroundColor: PBMCTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      body: RefreshIndicator(
        onRefresh: _refreshAppointments,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildFilterChips(),
            ),
            SliverFillRemaining(
              child: isLoading
                  ? Center(child: CircularProgressIndicator(color: PBMCTheme.secondaryColor))
                  : _hasError
                  ? _buildErrorState()
                  : filteredAppointments.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                itemCount: filteredAppointments.length,
                itemBuilder: (context, index) {
                  return _buildAppointmentCard(filteredAppointments[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: PBMCTheme.errorColor),
          const SizedBox(height: 16),
          Text(
            'Failed to Load Appointments',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please check your connection and try again',
            style: TextStyle(
              color: PBMCTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _refreshAppointments,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              foregroundColor: PBMCTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}