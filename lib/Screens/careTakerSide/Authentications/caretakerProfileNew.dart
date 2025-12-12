import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CaretakerProfileNewScreen extends StatefulWidget {
  const CaretakerProfileNewScreen({Key? key}) : super(key: key);

  @override
  State<CaretakerProfileNewScreen> createState() => _CaretakerProfileNewScreenState();
}

class _CaretakerProfileNewScreenState extends State<CaretakerProfileNewScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _profileData;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  String _formatAvailability(dynamic availability) {
    if (availability == null) return '-';
    try {
      if (availability is Map) {
        final from = availability['from'] ?? availability['start'] ?? availability['fromTime'];
        final to = availability['to'] ?? availability['end'] ?? availability['toTime'];
        if (from != null && to != null) return '$from - $to';
        if (from != null) return '$from';
      }
      return availability.toString();
    } catch (e) {
      return availability.toString();
    }
  }

  Future<void> _fetchProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _isLoading = false;
        _profileData = null;
      });
      return;
    }
    final doc = await FirebaseFirestore.instance.collection('caretaker_registration').doc(uid).get();
    setState(() {
      _isLoading = false;
      _profileData = doc.data();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Restore PBMC background and color scheme
    final bg = const Color(0xFF452B53); // original PBMC background
    final cardBg = Colors.white;
    final accent = const Color(0xFFA67DC8);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        automaticallyImplyLeading: false, // No back button since it's a tab
        centerTitle: true,
        title: const Text('Profile', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profileData == null
              ? const Center(child: Text('No profile data found.'))
              : SafeArea(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 18),
                        // Avatar + name directly on PBMC background (removed white card)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Column(
                            children: [
                              const SizedBox(height: 18),
                              Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  CircleAvatar(
                                    radius: 46,
                                    backgroundColor: Colors.grey.shade200,
                                    backgroundImage: _profileData!['id_proof_url'] != null ? NetworkImage(_profileData!['id_proof_url']) : null,
                                    child: _profileData!['id_proof_url'] == null ? Icon(Icons.person, size: 46, color: Colors.grey.shade600) : null,
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 6)]),
                                      padding: const EdgeInsets.all(8),
                                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${_profileData!['firstName'] ?? ''} ${_profileData!['lastName'] ?? ''}',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _profileData!['userType'] ?? '',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 28),
                            ],
                          ),
                        ),

                        SizedBox(height: 60),

                        // Bottom card: data tiles (email removed from top card and shown here as tiles)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 6))],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                              child: Column(
                                children: [
                                  _dataTile('Email', Icons.email, _profileData!['email'] ?? '-'),
                                  const SizedBox(height: 8),
                                 
                                  _dataTile('Experience', Icons.work, (_profileData!['experience']?.toString() ?? '-') + ' yrs'),
                                  const SizedBox(height: 8),
                                  // Removed Verified and Profile Completed per request
                                  _dataTile('Availability', Icons.schedule, _formatAvailability(_profileData?['availability'])),
                                  const SizedBox(height: 8),
                                  _dataTile('Location', Icons.location_on, _profileData!['location'] ?? '-'),
                                  const SizedBox(height: 8),
                                  _dataTile('Initial Amount', Icons.monetization_on, _profileData!['initial_amount']?.toString() ?? '-'),
                                  const SizedBox(height: 8),
                                  _dataTile('User Type', Icons.person, _profileData!['userType'] ?? '-'),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  // Removed unused _buildInfoRow helper — profile UI now uses styled menu tiles and card layout.

  Widget _dataTile(String label, IconData icon, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFA67DC8), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(value, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
