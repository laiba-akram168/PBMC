import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/careTakerSide/Authentications/login.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

class CaretakerProfileScreen extends StatefulWidget {
  final String userId;
  final String email;

  const CaretakerProfileScreen({
    Key? key,
    required this.userId,
    required this.email,
  }) : super(key: key);

  @override
  _CaretakerProfileScreenState createState() => _CaretakerProfileScreenState();
}

class _CaretakerProfileScreenState extends State<CaretakerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _specializationController = TextEditingController();
  final TextEditingController _hourlyRateController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  String _gender = 'Female';
  String _availability = 'Full-time';
  bool _isCertified = false;
  bool _isEditing = false;
  bool _isLoading = false;
  String? _profileImageUrl;
  File? _selectedImage;

  final List<String> _genders = ['Female', 'Male', 'Other'];
  final List<String> _availabilityOptions = [
    'Full-time',
    'Part-time',
    'On-call',
    'Not available'
  ];
  final List<String> _specializations = [
    'Elderly Care',
    'Postpartum Care',
    'Child Care',
    'Special Needs',
    'General Caretaker'
  ];

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final doc = await _firestore
          .collection('caretakers')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .get();

      if (doc.exists) {
        setState(() {
          _nameController.text = doc['name'] ?? '';
          _dobController.text = doc['dob'] ?? '';
          _phoneController.text = doc['phone'] ?? '';
          _addressController.text = doc['address'] ?? '';
          _experienceController.text = doc['experience']?.toString() ?? '';
          _specializationController.text = doc['specialization'] ?? '';
          _hourlyRateController.text = doc['hourlyRate']?.toString() ?? '';
          _bioController.text = doc['bio'] ?? '';
          _gender = doc['gender'] ?? 'Female';
          _availability = doc['availability'] ?? 'Full-time';
          _isCertified = doc['isCertified'] ?? false;
          _profileImageUrl = doc['profileImageUrl'];
        });
      } else {
        if (_nameController.text.isEmpty) {
          _nameController.text = widget.email.split('@').first;
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading profile: ${e.toString()}')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final fileBytes = await pickedFile.readAsBytes();
        final fileExtension = pickedFile.name.split('.').last;
        final fileName =
            'caretaker-profile-pictures/${FirebaseAuth.instance.currentUser!.uid}_${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

        await _uploadImageToSupabase(fileName, fileBytes);

        final publicUrl = Supabase.instance.client.storage
            .from('caretaker-documents')
            .getPublicUrl(fileName);

        setState(() {
          _profileImageUrl = publicUrl;
        });

        await _firestore
            .collection('caretakers')
            .doc(FirebaseAuth.instance.currentUser!.uid)
            .update({'profileImageUrl': _profileImageUrl});
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: ${e.toString()}')),
      );
    }
  }

  Future<void> _uploadImageToSupabase(String fileName, Uint8List fileBytes) async {
    setState(() => _isLoading = true);
    try {
      await _supabase.storage
          .from('caretaker-documents')
          .uploadBinary(
        fileName,
        fileBytes,
        fileOptions: FileOptions(
          contentType: 'image/${fileName.split('.').last}',
          upsert: true,
        ),
      );

      final imageUrl = _supabase.storage
          .from('caretaker-documents')
          .getPublicUrl(fileName);

      await _firestore.collection('caretakers').doc(widget.userId).update({
        'profileImageUrl': imageUrl,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      setState(() {
        _profileImageUrl = imageUrl;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: ${e.toString()}')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null || userId.isEmpty) {
        throw Exception('User not authenticated');
      }

      final age = _calculateAge();

      await _firestore.collection('caretakers').doc(userId).set({
        'name': _nameController.text.trim(),
        'dob': _dobController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'experience': _experienceController.text.trim(),
        'specialization': _specializationController.text.trim(),
        'hourlyRate': double.tryParse(_hourlyRateController.text) ?? 0,
        'bio': _bioController.text.trim(),
        'gender': _gender,
        'availability': _availability,
        'isCertified': _isCertified,
        'profileImageUrl': _profileImageUrl,
        'age': age,
        'lastUpdated': FieldValue.serverTimestamp(),
        'email': widget.email,
        'userId': userId,
      }, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Profile saved successfully')),
      );

      setState(() => _isEditing = false);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving profile: ${e.toString()}')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Sign out from Firebase
      await FirebaseAuth.instance.signOut();

      // Optional: Clear additional state (Supabase, cache, etc.)
      // await Supabase.instance.client.auth.signOut();

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const CSignInScreen()),
              (Route<dynamic> route) => false,
        );
      }
    } catch (e, stackTrace) {
      if (mounted) Navigator.of(context).pop();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: ${e.toString()}'),
            duration: const Duration(seconds: 4),
          ),
        );
      }

      debugPrint('Logout error: $e\n$stackTrace');
    }
  }

  void _toggleEdit() {
    if (_isEditing) {
      _saveProfile();
    } else {
      setState(() => _isEditing = !_isEditing);
    }
  }

  int _calculateAge() {
    if (_dobController.text.isEmpty) return 0;
    try {
      final dob = DateFormat('yyyy-MM-dd').parse(_dobController.text);
      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month ||
          (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final primaryColor = theme.primaryColor;
    final cardColor = isDarkMode ? Colors.grey[800]! : Colors.white;
    final age = _calculateAge();

    return Scaffold(
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 220.0,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            primaryColor.withOpacity(0.8),
                            primaryColor.withOpacity(0.2),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: GestureDetector(
                          onTap: _isEditing ? _pickImage : null,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor:
                                Colors.white.withOpacity(0.3),
                                backgroundImage: _selectedImage != null
                                    ? FileImage(_selectedImage!)
                                    : _profileImageUrl != null
                                    ? NetworkImage(_profileImageUrl!)
                                    : null,
                                child: _selectedImage == null &&
                                    _profileImageUrl == null
                                    ? Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Colors.white,
                                )
                                    : null,
                              ),
                              if (_isEditing)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.edit,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              if (_isCertified)
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  child: Container(
                                    padding: EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.verified,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(_isEditing ? Icons.save : Icons.edit,
                      color: Colors.white),
                  onPressed: _isLoading ? null : _toggleEdit,
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(
                              _nameController.text.isEmpty
                                  ? 'Caretaker'
                                  : _nameController.text,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStatItem(
                                  Icons.cake,
                                  'Age',
                                  age == 0 ? '--' : '$age years',
                                ),
                                _buildStatItem(
                                  Icons.work_outline,
                                  'Experience',
                                  _experienceController.text.isEmpty
                                      ? '--'
                                      : '${_experienceController.text} yrs',
                                ),
                                _buildStatItem(
                                  Icons.attach_money,
                                  'Rate',
                                  _hourlyRateController.text.isEmpty
                                      ? '--'
                                      : '\$${_hourlyRateController.text}/hr',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    _buildSectionHeader(
                        'Personal Information', Icons.person_outline),
                    _buildEditableCard(
                      cardColor,
                      children: [
                        _buildEditableField(
                          'Full Name',
                          _nameController,
                          icon: Icons.person,
                          isEditing: _isEditing,
                        ),
                        _buildDateField(
                          'Date of Birth',
                          _dobController,
                          icon: Icons.cake,
                          isEditing: _isEditing,
                        ),
                        _buildDropdownField(
                          'Gender',
                          _genders,
                          _gender,
                              (value) => setState(() => _gender = value ?? 'Female'),
                          icon: Icons.transgender,
                          isEditing: _isEditing,
                        ),
                        _buildEditableField(
                          'Phone Number',
                          _phoneController,
                          icon: Icons.phone,
                          isEditing: _isEditing,
                          keyboardType: TextInputType.phone,
                        ),
                        _buildEditableField(
                          'Address',
                          _addressController,
                          icon: Icons.home,
                          isEditing: _isEditing,
                          maxLines: 2,
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildSectionHeader(
                        'Professional Information', Icons.work_outline),
                    _buildEditableCard(
                      cardColor,
                      children: [
                        _buildDropdownField(
                          'Specialization',
                          _specializations,
                          _specializationController.text,
                              (value) => _specializationController.text = value ?? '',
                          icon: Icons.medical_services,
                          isEditing: _isEditing,
                        ),
                        _buildEditableField(
                          'Years of Experience',
                          _experienceController,
                          icon: Icons.work_history,
                          isEditing: _isEditing,
                          keyboardType: TextInputType.number,
                          validator: (value) =>
                              _validateNumber(value, 'experience'),
                        ),
                        _buildEditableField(
                          'Hourly Rate (\$)',
                          _hourlyRateController,
                          icon: Icons.attach_money,
                          isEditing: _isEditing,
                          keyboardType: TextInputType.number,
                          validator: (value) =>
                              _validateNumber(value, 'hourly rate'),
                        ),
                        _buildDropdownField(
                          'Availability',
                          _availabilityOptions,
                          _availability,
                              (value) => setState(() => _availability = value ?? 'Full-time'),
                          icon: Icons.calendar_today,
                          isEditing: _isEditing,
                        ),
                        _buildSwitchField(
                          'Certified Professional',
                          _isCertified,
                              (value) => setState(() => _isCertified = value),
                          icon: Icons.verified,
                          isEditing: _isEditing,
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildSectionHeader('About Me', Icons.info_outline),
                    _buildEditableCard(
                      cardColor,
                      children: [
                        _buildEditableField(
                          'Bio/Description',
                          _bioController,
                          icon: Icons.description,
                          isEditing: _isEditing,
                          maxLines: 4,
                        ),
                      ],
                    ),
                    SizedBox(height: 24),
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _logout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout, size: 20),
                              SizedBox(width: 8),
                              Text('Logout',
                                  style: TextStyle(fontSize: 16)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable widget methods (same as in MotherProfileScreen)
  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Theme.of(context).primaryColor),
        ),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(left: 8, bottom: 8, top: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: Theme.of(context).primaryColor),
          ),
          SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableCard(Color cardColor, {required List<Widget> children}) {
    return Card(
      color: cardColor,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      shadowColor: Colors.black.withOpacity(0.1),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: children.map((child) {
            return Column(
              children: [
                child,
                if (child != children.last) Divider(height: 24, thickness: 0.5),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEditableField(
      String label,
      TextEditingController controller, {
        required IconData icon,
        required bool isEditing,
        TextInputType keyboardType = TextInputType.text,
        String? Function(String?)? validator,
        int maxLines = 1,
      }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? TextFormField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Colors.grey.withOpacity(0.5),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Colors.grey.withOpacity(0.5),
                ),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            keyboardType: keyboardType,
            maxLines: maxLines,
            validator: validator ??
                    (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter $label';
                  }
                  return null;
                },
          )
              : InkWell(
            onTap: () {
              if (!isEditing) return;
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey.withOpacity(0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    controller.text.isEmpty
                        ? 'Not specified'
                        : controller.text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(
      String label,
      TextEditingController controller, {
        required IconData icon,
        required bool isEditing,
      }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? TextFormField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              suffixIcon: IconButton(
                icon: Icon(Icons.calendar_today, size: 20),
                onPressed: () => _selectDate(context, controller),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            readOnly: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please select $label';
              }
              return null;
            },
          )
              : InkWell(
            onTap:
            isEditing ? () => _selectDate(context, controller) : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey.withOpacity(0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    controller.text.isEmpty
                        ? 'Not specified'
                        : controller.text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
      String label,
      List<String> options,
      String value,
      ValueChanged<String?> onChanged, {
        required IconData icon,
        required bool isEditing,
      }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? DropdownButtonFormField<String>(
            value: value.isEmpty ? null : value,
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
            ),
            items: options.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
            onChanged: onChanged,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please select $label';
              }
              return null;
            },
          )
              : InkWell(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey.withOpacity(0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    value.isEmpty ? 'Not specified' : value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchField(
      String label,
      bool value,
      ValueChanged<bool> onChanged, {
        required IconData icon,
        required bool isEditing,
      }) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? SwitchListTile(
            title: Text(
              label,
              style: TextStyle(
                fontSize: 16,
              ),
            ),
            value: value,
            onChanged: onChanged,
            contentPadding: EdgeInsets.zero,
            activeColor: Theme.of(context).primaryColor,
          )
              : Container(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Colors.grey.withOpacity(0.05),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      value ? 'Yes' : 'No',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: value,
                  onChanged: null,
                  activeColor: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String? _validateNumber(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }
    final number = double.tryParse(value);
    if (number == null || number <= 0) {
      return 'Please enter a valid number for $fieldName';
    }
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _experienceController.dispose();
    _specializationController.dispose();
    _hourlyRateController.dispose();
    _bioController.dispose();
    super.dispose();
  }
}