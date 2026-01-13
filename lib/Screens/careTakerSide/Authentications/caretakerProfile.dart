import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:pbmc/Screens/careTakerSide/Authentications/login.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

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
  final TextEditingController _specializationController =
      TextEditingController();
  final TextEditingController _hourlyRateController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  String _gender = 'Female';
  String _availability = 'Full-time';
  bool _isCertified = false;
  bool _isEditing = false;
  bool _isLoading = false;

  File? _selectedImage;

  final List<String> _genders = ['Female', 'Male', 'Other'];
  final List<String> _availabilityOptions = [
    'Full-time',
    'Part-time',
    'On-call',
    'Not available',
  ];
  final List<String> _specializations = [
    'Elderly Care',
    'Postpartum Care',
    'Child Care',
    'Special Needs',
    'General Caretaker',
  ];

  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _fetchCaretakerProfile();
  }

  Future<void> _fetchCaretakerProfile() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('caretaker_registration')
          .doc(widget.userId)
          .get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          _nameController.text =
              (data['firstName'] ?? '') + ' ' + (data['lastName'] ?? '');
          _phoneController.text = data['phone']?.toString() ?? '';
          _experienceController.text = data['experience']?.toString() ?? '';
          _profileImageUrl = data['id_proof_url'];
          _bioController.text = data['bio']?.toString() ?? '';
          _dobController.text = data['dateOfBirth']?.toString() ?? '';
          _gender = data['gender']?.toString() ?? 'Female';
          _addressController.text = data['address']?.toString() ?? '';
          _hourlyRateController.text = data['hourlyRate']?.toString() ?? '';
          _specializationController.text =
              data['specialization']?.toString() ?? '';
          _availability = data['availability']?.toString() ?? 'Full-time';
          _isCertified = data['certified'] == true;
        }
      }
    } catch (e) {
      // Optionally show error
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    if (!_isEditing) return;
    final picker = ImagePicker();
    final res = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (res != null) {
      setState(() => _selectedImage = File(res.path));
    }
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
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

  /// LOCAL-ONLY "logout": just navigate to sign-in (no Firebase signOut).
  Future<void> _logout() async {
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const CSignInScreen()),
      (route) => false,
    );
  }

  void _toggleEdit() {
    // If turning OFF edit mode, validate the form (no save since no backend)
    if (_isEditing) {
      if (_formKey.currentState?.validate() ?? false) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated locally')),
        );
      }
    } else {
      setState(() => _isEditing = true);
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
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final primaryColor = PBMCTheme.caretakerPrimary;
    final cardColor = PBMCTheme.caretakerCardSoft;
    final age = _calculateAge();

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              decoration: const BoxDecoration(
                gradient: PBMCTheme.caretakerSideGradient,
              ),
              child: Form(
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
                              decoration: const BoxDecoration(
                                gradient: PBMCTheme.caretakerSideGradient,
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 40.0),
                                child: GestureDetector(
                                  onTap: _pickImage,
                                  child: Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 50,
                                        backgroundColor: PBMCTheme
                                            .caretakerAccent
                                            .withOpacity(0.3),
                                        backgroundImage: _selectedImage != null
                                            ? FileImage(_selectedImage!)
                                            : (_profileImageUrl != null
                                                  ? NetworkImage(
                                                      _profileImageUrl!,
                                                    )
                                                  : null),
                                        child:
                                            _selectedImage == null &&
                                                _profileImageUrl == null
                                            ? const Icon(
                                                Icons.person,
                                                size: 50,
                                                color:
                                                    PBMCTheme.caretakerPrimary,
                                              )
                                            : null,
                                      ),
                                      if (_isEditing)
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: primaryColor,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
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
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.green,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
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
                          icon: Icon(
                            _isEditing ? Icons.save : Icons.edit,
                            color: PBMCTheme.caretakerPrimary,
                          ),
                          onPressed: _toggleEdit,
                        ),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Card(
                              color: cardColor,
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
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1A3A2E),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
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
                            const SizedBox(height: 20),
                            _buildSectionHeader(
                              'Personal Information',
                              Icons.person_outline,
                            ),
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
                                  (value) => setState(
                                    () => _gender = value ?? 'Female',
                                  ),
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
                            const SizedBox(height: 16),
                            _buildSectionHeader(
                              'Professional Information',
                              Icons.work_outline,
                            ),
                            _buildEditableCard(
                              cardColor,
                              children: [
                                _buildDropdownField(
                                  'Specialization',
                                  _specializations,
                                  _specializationController.text.isEmpty
                                      ? 'General Caretaker'
                                      : _specializationController.text,
                                  (value) => setState(
                                    () => _specializationController.text =
                                        value ?? 'General Caretaker',
                                  ),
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
                                  (value) => setState(
                                    () => _availability = value ?? 'Full-time',
                                  ),
                                  icon: Icons.calendar_today,
                                  isEditing: _isEditing,
                                ),
                                _buildSwitchField(
                                  'Certified Professional',
                                  _isCertified,
                                  (value) =>
                                      setState(() => _isCertified = value),
                                  icon: Icons.verified,
                                  isEditing: _isEditing,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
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
                            const SizedBox(height: 24),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _logout,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.logout, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'Logout',
                                        style: TextStyle(fontSize: 16),
                                      ),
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
                  ],
                ),
              ),
            ),
    );
  }

  // ===== Reusable UI pieces =====
  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerAccent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: PBMCTheme.caretakerPrimary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Color(0xFF1A3A2E),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF4A5A54),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8, top: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: PBMCTheme.caretakerPrimary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A3A2E),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      shadowColor: Colors.black.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: children
              .map(
                (child) => Column(
                  children: [
                    child,
                    if (child != children.last)
                      const Divider(height: 24, thickness: 0.5),
                  ],
                ),
              )
              .toList(),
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerAccent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: PBMCTheme.caretakerPrimary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: label,
                    labelStyle: const TextStyle(color: Color(0xFF4A5A54)),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      borderSide: BorderSide(color: PBMCTheme.caretakerAccent),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      borderSide: BorderSide(color: PBMCTheme.caretakerAccent),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      borderSide: BorderSide(color: PBMCTheme.caretakerPrimary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  keyboardType: keyboardType,
                  maxLines: maxLines,
                  validator:
                      validator ??
                      (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter $label';
                        }
                        return null;
                      },
                )
              : InkWell(
                  onTap: () {},
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: PBMCTheme.caretakerCardSoft,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4A5A54),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.text.isEmpty
                              ? 'Not specified'
                              : controller.text,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1A3A2E),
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerAccent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: PBMCTheme.caretakerPrimary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: label,
                    labelStyle: const TextStyle(color: Color(0xFF4A5A54)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today, size: 20, color: PBMCTheme.caretakerPrimary),
                      onPressed: () => _selectDate(context, controller),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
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
                  onTap: isEditing
                      ? () => _selectDate(context, controller)
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: PBMCTheme.caretakerCardSoft,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4A5A54),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.text.isEmpty
                              ? 'Not specified'
                              : controller.text,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1A3A2E),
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerAccent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: PBMCTheme.caretakerPrimary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? DropdownButtonFormField<String>(
                  value: value.isEmpty ? null : value,
                  decoration: InputDecoration(
                    labelText: label,
                    labelStyle: const TextStyle(color: Color(0xFF4A5A54)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  items: options
                      .map(
                        (String v) =>
                            DropdownMenuItem<String>(
                              value: v,
                              child: Text(v, style: const TextStyle(color: Color(0xFF1A3A2E))),
                            ),
                      )
                      .toList(),
                  onChanged: onChanged,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Please select $label';
                    }
                    return null;
                  },
                )
              : InkWell(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: PBMCTheme.caretakerCardSoft,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4A5A54),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          value.isEmpty ? 'Not specified' : value,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1A3A2E),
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerAccent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: PBMCTheme.caretakerPrimary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? SwitchListTile(
                  title: Text(label, style: const TextStyle(fontSize: 16, color: Color(0xFF1A3A2E))),
                  value: value,
                  onChanged: onChanged,
                  contentPadding: EdgeInsets.zero,
                  activeColor: PBMCTheme.caretakerPrimary,
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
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
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4A5A54),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            value ? 'Yes' : 'No',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1A3A2E),
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: value,
                        onChanged: null,
                        activeColor: PBMCTheme.caretakerPrimary,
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
