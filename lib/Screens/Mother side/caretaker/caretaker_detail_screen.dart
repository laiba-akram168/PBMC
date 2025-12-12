import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../constants/pbmc_theme.dart';

class CaretakerDetailScreen extends StatelessWidget {
  // Helper for info rows
  static Widget infoRow(IconData icon, String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        SizedBox(width: 8),
        Flexible(child: Text(text, style: TextStyle(color: Colors.white70, fontSize: 15))),
      ],
    );
  }
  final Map<String, dynamic> caretaker;
  const CaretakerDetailScreen({Key? key, required this.caretaker}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final profileUrl = caretaker['profile_url'] ?? null;
    final name = ((caretaker['firstName'] ?? '') + ' ' + (caretaker['lastName'] ?? '')).trim();
    final availableFrom = caretaker['availability']?['from'] ?? '-';
    final availableTo = caretaker['availability']?['to'] ?? '-';
    final initialAmount = caretaker['initial_amount'] ?? '-';
    final location = caretaker['location'] ?? '-';
    final experience = caretaker['experience']?.toString() ?? '-';
    final email = caretaker['email'] ?? '-';
    final uid = caretaker['uid'] ?? '';

    void _showQueryForm(BuildContext context) {
      final currentUser = FirebaseAuth.instance.currentUser;
      final motherUid = currentUser?.uid ?? '';
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: PBMCTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        builder: (context) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20.r,
              right: 20.r,
              top: 20.r,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20.r,
            ),
            child: _QueryForm(
              caretakerUid: uid,
              caretakerEmail: email,
              availableFrom: availableFrom,
              availableTo: availableTo,
              motherUid: motherUid,
            ),
          );
        },
      );
    }

  return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Caretaker Details', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [PBMCTheme.cardColor, PBMCTheme.primaryColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: 10.h),
                // Profile Section
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 130.r,
                        height: 130.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [PBMCTheme.secondaryColor.withOpacity(0.3), PBMCTheme.primaryColor.withOpacity(0.5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 16,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 55.r,
                        backgroundColor: Colors.white,
                        backgroundImage: (profileUrl != null && profileUrl != '')
                            ? NetworkImage(profileUrl)
                            : null,
                        child: (profileUrl == null || profileUrl == '')
                            ? Icon(Icons.person, size: 55.r, color: Colors.grey)
                            : null,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18.h),
                Text(name.isEmpty ? '-' : name,
                  style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
                SizedBox(height: 10.h),
                CaretakerDetailScreen.infoRow(Icons.email, email),
                SizedBox(height: 6.h),
                CaretakerDetailScreen.infoRow(Icons.location_on, location),
                SizedBox(height: 6.h),
                CaretakerDetailScreen.infoRow(Icons.work, 'Experience: $experience years'),
                SizedBox(height: 6.h),
                CaretakerDetailScreen.infoRow(Icons.access_time, 'Available: $availableFrom - $availableTo'),
                SizedBox(height: 6.h),
                CaretakerDetailScreen.infoRow(Icons.attach_money, 'Initial Amount: PKR $initialAmount'),
                SizedBox(height: 24.h),
                // Services Section
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18.r),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: Colors.white24, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Services Offered', style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                      SizedBox(height: 12.h),
                      SizedBox(
                        height: 220.h,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('services')
                              .where('caretakerUid', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Center(child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return Center(child: Text('Error loading services', style: TextStyle(color: Colors.white)));
                            }
                            final docs = snapshot.data?.docs ?? [];
                            if (docs.isEmpty) {
                              return Center(child: Text('No services found.', style: TextStyle(color: Colors.white70)));
                            }
                            return ListView.separated(
                              itemCount: docs.length,
                              separatorBuilder: (_, __) => Divider(color: Colors.white24),
                              itemBuilder: (context, i) {
                                final data = docs[i].data() as Map<String, dynamic>?;
                                final serviceName = data?['serviceName'] ?? '-';
                                final price = data?['price'] ?? '-';
                                return Padding(
                                  padding: EdgeInsets.symmetric(vertical: 4.h),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle_outline, color: PBMCTheme.secondaryColor, size: 22),
                                      SizedBox(width: 10.w),
                                      Expanded(child: Text(serviceName, style: TextStyle(color: Colors.white, fontSize: 16.sp))),
                                      Text('PKR $price', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15.sp)),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 28.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.secondaryColor,
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                      elevation: 6,
                    ),
                    onPressed: () {
                      _showQueryForm(context);
                    },
                    child: Text('Submit a Query', style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  // Helper for info rows
  Widget _infoRow(IconData icon, String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        SizedBox(width: 8),
        Flexible(child: Text(text, style: TextStyle(color: Colors.white70, fontSize: 15))),
      ],
    );
  }
  }

}

class _QueryForm extends StatefulWidget {
  final String caretakerUid;
  final String caretakerEmail;
  final String availableFrom;
  final String availableTo;
  final String motherUid;
  const _QueryForm({Key? key, required this.caretakerUid, required this.caretakerEmail, required this.availableFrom, required this.availableTo, required this.motherUid}) : super(key: key);

  @override
  State<_QueryForm> createState() => _QueryFormState();
}

class _QueryFormState extends State<_QueryForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  TimeOfDay? _fromTime;
  TimeOfDay? _toTime;
  List<String> _selectedServices = [];

  @override
  void dispose() {
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String timeStr) {
    // Expects format like '09:00 AM' or '18:00'
    try {
      final time = TimeOfDay.fromDateTime(DateTime.parse('2020-01-01 ' + (timeStr.length <= 5 ? timeStr : timeStr.replaceAll(RegExp(r'[^0-9:]'), ''))));
      return time;
    } catch (_) {
      // fallback for '09:00 AM' format
      final match = RegExp(r'^(\d{1,2}):(\d{2}) ?([AP]M)?').firstMatch(timeStr);
      if (match != null) {
        int hour = int.parse(match.group(1)!);
        int minute = int.parse(match.group(2)!);
        if (match.group(3) != null) {
          if (match.group(3) == 'PM' && hour < 12) hour += 12;
          if (match.group(3) == 'AM' && hour == 12) hour = 0;
        }
        return TimeOfDay(hour: hour, minute: minute);
      }
    }
    return null;
  }


    
  Future<void> _pickFromTime(BuildContext context) async {
    final availableFrom = _parseTime(widget.availableFrom) ?? TimeOfDay(hour: 0, minute: 0);
    final availableTo = _parseTime(widget.availableTo) ?? TimeOfDay(hour: 23, minute: 59);
    final picked = await showTimePicker(
      context: context,
      initialTime: _fromTime ?? availableFrom,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: PBMCTheme.secondaryColor,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: PBMCTheme.cardColor,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final pickedMinutes = picked.hour * 60 + picked.minute;
      final fromMinutes = availableFrom.hour * 60 + availableFrom.minute;
      final toMinutes = availableTo.hour * 60 + availableTo.minute;
      if (pickedMinutes >= fromMinutes && pickedMinutes <= toMinutes) {
        setState(() => _fromTime = picked);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select a time within available hours (${widget.availableFrom} - ${widget.availableTo})'), backgroundColor: PBMCTheme.secondaryColor),
        );
      }
    }
  }

  Future<void> _pickToTime(BuildContext context) async {
    final availableFrom = _parseTime(widget.availableFrom) ?? TimeOfDay(hour: 0, minute: 0);
    final availableTo = _parseTime(widget.availableTo) ?? TimeOfDay(hour: 23, minute: 59);
    final picked = await showTimePicker(
      context: context,
      initialTime: _toTime ?? availableTo,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: PBMCTheme.secondaryColor,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: PBMCTheme.cardColor,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final pickedMinutes = picked.hour * 60 + picked.minute;
      final fromMinutes = availableFrom.hour * 60 + availableFrom.minute;
      final toMinutes = availableTo.hour * 60 + availableTo.minute;
      if (pickedMinutes >= fromMinutes && pickedMinutes <= toMinutes) {
        setState(() => _toTime = picked);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select a time within available hours (${widget.availableFrom} - ${widget.availableTo})'), backgroundColor: PBMCTheme.secondaryColor),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    if (_fromTime == null || _toTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select both From and To times'), backgroundColor: PBMCTheme.secondaryColor),
      );
      return;
    }
    final fromMinutes = _fromTime!.hour * 60 + _fromTime!.minute;
    final toMinutes = _toTime!.hour * 60 + _toTime!.minute;
    if (fromMinutes >= toMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('From Time must be before To Time'), backgroundColor: PBMCTheme.secondaryColor),
      );
      return;
    }
    if (_selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select at least one service'), backgroundColor: PBMCTheme.secondaryColor),
      );
      return;
    }
    try {
      // Fetch mother's name from users collection
      String motherName = '';
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(widget.motherUid).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null) {
          motherName = ((data['firstName'] ?? '') + ' ' + (data['lastName'] ?? '')).trim();
          if (motherName.isEmpty && data['displayName'] != null) motherName = data['displayName'];
        }
      }
      await FirebaseFirestore.instance.collection('job_requests').add({
        'caretakerUid': widget.caretakerUid,
        'caretakerEmail': widget.caretakerEmail,
        'motherUid': widget.motherUid,
        'motherName': motherName,
        'address': _addressController.text.trim(),
        'fromTime': _fromTime!.format(context),
        'toTime': _toTime!.format(context),
        'description': _descriptionController.text.trim(),
        'services': _selectedServices,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Query submitted!'), backgroundColor: PBMCTheme.secondaryColor),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit request'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Submit a Query', style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 16.h),
            TextFormField(
              controller: _addressController,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Address',
                labelStyle: TextStyle(color: Colors.white70),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Please enter address' : null,
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _pickFromTime(context),
                    child: AbsorbPointer(
                      child: TextFormField(
                        style: TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'From Time',
                          labelStyle: TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: Colors.white10,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
                        ),
                        controller: TextEditingController(
                          text: _fromTime == null ? '' : _fromTime!.format(context),
                        ),
                        validator: (v) => _fromTime == null ? 'Select From Time' : null,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _pickToTime(context),
                    child: AbsorbPointer(
                      child: TextFormField(
                        style: TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'To Time',
                          labelStyle: TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: Colors.white10,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
                        ),
                        controller: TextEditingController(
                          text: _toTime == null ? '' : _toTime!.format(context),
                        ),
                        validator: (v) => _toTime == null ? 'Select To Time' : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            TextFormField(
              controller: _descriptionController,
              style: TextStyle(color: Colors.white),
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                labelStyle: TextStyle(color: Colors.white70),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
              // Description is optional; no validation error for empty value
              validator: (v) => null,
            ),
            SizedBox(height: 16.h),
            Text('Select Services', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 8.h),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('services')
                  .where('caretakerUid', isEqualTo: widget.caretakerUid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text('Error loading services', style: TextStyle(color: Colors.white));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Text('No services found.', style: TextStyle(color: Colors.white70));
                }
                return Column(
                  children: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>?;
                    final serviceName = data?['serviceName'] ?? '-';
                    return CheckboxListTile(
                      value: _selectedServices.contains(serviceName),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedServices.add(serviceName);
                          } else {
                            _selectedServices.remove(serviceName);
                          }
                        });
                      },
                      title: Text(serviceName, style: TextStyle(color: Colors.white)),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: PBMCTheme.secondaryColor,
                      checkColor: Colors.white,
                    );
                  }).toList(),
                );
              },
            ),
            SizedBox(height: 24.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.secondaryColor,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                onPressed: _submit,
                child: Text('Submit', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}