import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/app_settings.dart';
import '../../../core/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pbmc/Screens/Mother%20side/auth/login.dart';
import 'package:http/http.dart' as http;
import '../../../constants/pbmc_theme.dart';
import 'package:uuid/uuid.dart';

class MotherProfileScreen extends StatefulWidget {
  final String userId;
  final String email;

  const MotherProfileScreen({
    Key? key,
    required this.userId,
    required this.email,
  }) : super(key: key);

  @override
  _MotherProfileScreenState createState() => _MotherProfileScreenState();
}

class _MotherProfileScreenState extends State<MotherProfileScreen>
    with SingleTickerProviderStateMixin {
  static const String _cloudName = 'dnxnnhrag';
  static const String _uploadPreset = 'pbmc_unsigned';

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _deliveryDateController = TextEditingController();
  final TextEditingController _bloodTypeController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _prePregnancyWeightController =
      TextEditingController();
  final TextEditingController _currentWeightController =
      TextEditingController();

  String _deliveryType = 'Vaginal';
  String _feedingMethod = 'Breastfeeding';
  bool _hasComplications = false;
  bool _isEditing = false;
  bool _isLoading = false;
  bool _isImageLoading = false;
  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;
  File? _selectedImage;
  final List<String> _bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];
  final List<String> _deliveryTypes = [
    'Vaginal',
    'C-Section',
    'Assisted Vaginal',
    'Other',
  ];
  final List<String> _feedingMethods = [
    'Breastfeeding',
    'Formula',
    'Mixed',
    'Other',
  ];
  String? _profileImageUrl;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.userId.isNotEmpty) _loadProfile();

    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _dobController.dispose();
    _deliveryDateController.dispose();
    _bloodTypeController.dispose();
    _heightController.dispose();
    _prePregnancyWeightController.dispose();
    _currentWeightController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: controller.text.isEmpty
          ? DateTime.now()
          : DateFormat('yyyy-MM-dd').parse(controller.text),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: PBMCTheme.primaryColor,
              onPrimary: Colors.white,
              surface: PBMCTheme.cardColor,
              onSurface: PBMCTheme.textPrimary,
            ),
            dialogBackgroundColor:
                Theme.of(context).brightness == Brightness.dark
                ? PBMCTheme.cardColor
                : Colors.white,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: PBMCTheme.primaryColor,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => controller.text = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  final _imagePicker = ImagePicker();

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final uid = widget.userId;
      final doc = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        _nameController.text = data['name'] ?? '';
        _dobController.text = data['dob'] ?? '';
        _deliveryDateController.text = data['deliveryDate'] ?? '';
        _bloodTypeController.text = data['bloodType'] ?? '';
        _heightController.text = data['height']?.toString() ?? '';
        _prePregnancyWeightController.text =
            data['prePregnancyWeight']?.toString() ?? '';
        _currentWeightController.text = data['currentWeight']?.toString() ?? '';
        _deliveryType = data['deliveryType'] ?? 'Vaginal';
        _feedingMethod = data['feedingMethod'] ?? 'Breastfeeding';
        _hasComplications = data['hasComplications'] ?? false;
        _profileImageUrl = data['profileImageUrl'];
      }
    } catch (e) {
      _showErrorMessage('Error loading profile: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() {
      _pickedImage = picked;
    });

    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      setState(() => _pickedImageBytes = bytes);
    } else {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<String> _uploadImageToCloudinary(
    Uint8List bytes,
    String fileName,
  ) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['public_id'] = fileName.split('.').first
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    final streamed = await request.send();
    final resp = await http.Response.fromStream(streamed);

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final data = json.decode(resp.body) as Map<String, dynamic>;
      final url = (data['secure_url'] ?? data['url'])?.toString();
      if (url == null || url.isEmpty) {
        throw Exception('Cloudinary response missing URL');
      }
      return url;
    } else {
      throw Exception(
        'Cloudinary upload failed (${resp.statusCode}): ${resp.body}',
      );
    }
  }

  Future<void> _uploadImage() async {
    if (_pickedImage == null) return;

    setState(() => _isImageLoading = true);
    final bytes = await _pickedImage!.readAsBytes();
    final fileExt = _pickedImage!.path.split('.').last.toLowerCase();
    final safeExt = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(fileExt)
        ? fileExt
        : 'jpg';
    final fileName = '${const Uuid().v4()}.$safeExt';

    try {
      final publicUrl = await _uploadImageToCloudinary(bytes, fileName);

      setState(() {
        _profileImageUrl = publicUrl;
        _pickedImageBytes = bytes;
        _isImageLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile image uploaded successfully'),
          backgroundColor: PBMCTheme.successColor,
        ),
      );
    } catch (e) {
      setState(() => _isImageLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      if (_pickedImageBytes != null || _selectedImage != null) {
        await _uploadImage();
      }

      final uid = widget.userId;
      final docRef = FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(uid);

      await docRef.set({
        'email': widget.email,
        'name': _nameController.text.trim(),
        'dob': _dobController.text.trim(),
        'deliveryDate': _deliveryDateController.text.trim(),
        'bloodType': _bloodTypeController.text.trim(),
        'height': double.tryParse(_heightController.text),
        'prePregnancyWeight': double.tryParse(
          _prePregnancyWeightController.text,
        ),
        'currentWeight': double.tryParse(_currentWeightController.text),
        'deliveryType': _deliveryType,
        'feedingMethod': _feedingMethod,
        'hasComplications': _hasComplications,
        'profileImageUrl': _profileImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _showSuccessDialog();
    } catch (e) {
      _showErrorMessage('Error saving profile: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Future<void> _logout() async {
  //   try {
  //     // Clear SharedPreferences to remove persistent login
  //     final prefs = await SharedPreferences.getInstance();
  //     await prefs.clear();

  //     // Sign out from Firebase
  //     await FirebaseAuth.instance.signOut();

  //     // Navigate to login screen
  //     if (!mounted) return;
  //     Navigator.pushAndRemoveUntil(
  //       context,
  //       MaterialPageRoute(builder: (context) => LoginScreen()),
  //       (route) => false, // Remove all previous routes
  //     );
  //   } catch (e) {
  //     debugPrint('Logout error: $e');
  //   }
  // }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(20),
        child: Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: PBMCTheme.cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PBMCTheme.successColor.withOpacity(0.2),
                  border: Border.all(
                    color: PBMCTheme.successColor.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.check_circle,
                  size: 50,
                  color: PBMCTheme.successColor,
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Profile Saved!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.accentColor,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Your changes have been successfully saved.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: PBMCTheme.textSecondary),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: PBMCTheme.accentColor,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() => _isEditing = false);
                  },
                  child: Text('OK', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: PBMCTheme.errorColor),
            SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PBMCTheme.cardColor
            : Colors.white,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: PBMCTheme.errorColor.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImage() {
    ImageProvider? imageProvider;

    if (kIsWeb && _pickedImageBytes != null) {
      imageProvider = MemoryImage(_pickedImageBytes!);
    } else if (!kIsWeb && _selectedImage != null) {
      imageProvider = FileImage(_selectedImage!);
    } else if (_profileImageUrl != null) {
      imageProvider = NetworkImage(_profileImageUrl!);
    }

    return GestureDetector(
      onTap: _isEditing ? () async => await _pickImage() : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: _isImageLoading
                  ? CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation(PBMCTheme.accentColor),
                    )
                  : ClipOval(
                      child: imageProvider != null
                          ? Image(image: imageProvider, fit: BoxFit.cover)
                          : Icon(
                              Icons.person,
                              size: 50,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                    ),
            ),
            if (_isEditing)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: PBMCTheme.primaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.camera_alt,
                    size: 16,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return AnimatedSwitcher(
      duration: Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: _isEditing
          ? Padding(
              key: ValueKey('save-button'),
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.successColor,
                  foregroundColor:
                      Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 4,
                  shadowColor: PBMCTheme.successColor.withOpacity(0.3),
                ),
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  if (_formKey.currentState!.validate()) {
                    await _saveProfile();
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.save, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Save Profile',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : SizedBox.shrink(key: ValueKey('empty-button')),
    );
  }

  Widget _buildEditableField(
    String label,
    TextEditingController controller, {
    required IconData icon,
    required bool isEditing,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool isDateField = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: PBMCTheme.secondaryColor),
          ),
          SizedBox(width: 16),
          Expanded(
            child: isEditing
                ? TextFormField(
                    controller: controller,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? PBMCTheme.textPrimary
                          : const Color(0xFF2A1E33),
                    ),
                    decoration: InputDecoration(
                      labelText: label,
                      labelStyle: TextStyle(color: PBMCTheme.textSecondary),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: PBMCTheme.primaryColor.withOpacity(0.3),
                        ),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: PBMCTheme.secondaryColor),
                      ),
                      suffixIcon: isDateField
                          ? IconButton(
                              icon: Icon(
                                Icons.calendar_today,
                                size: 20,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                              onPressed: () => _selectDate(context, controller),
                            )
                          : null,
                    ),
                    keyboardType: keyboardType,
                    readOnly: isDateField,
                    onTap: isDateField
                        ? () => _selectDate(context, controller)
                        : null,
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
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {},
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            controller.text.isEmpty
                                ? 'Not specified'
                                : controller.text,
                            style: TextStyle(
                              fontSize: 16,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? PBMCTheme.textPrimary
                                  : const Color(0xFF2A1E33),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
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
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: PBMCTheme.secondaryColor),
          ),
          SizedBox(width: 16),
          Expanded(
            child: isEditing
                ? DropdownButtonFormField<String>(
                    value: value.isEmpty ? null : value,
                    decoration: InputDecoration(
                      labelText: label,
                      labelStyle: TextStyle(color: PBMCTheme.textSecondary),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: PBMCTheme.primaryColor.withOpacity(0.3),
                        ),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: PBMCTheme.secondaryColor),
                      ),
                    ),
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? PBMCTheme.textPrimary
                          : const Color(0xFF2A1E33),
                    ),
                    dropdownColor: PBMCTheme.cardColor,
                    icon: Icon(
                      Icons.arrow_drop_down,
                      color: PBMCTheme.textSecondary,
                    ),
                    iconSize: 24,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(12),
                    items: options.map((String v) {
                      return DropdownMenuItem<String>(
                        value: v,
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            v,
                            style: TextStyle(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? PBMCTheme.textPrimary
                                  : const Color(0xFF2A1E33),
                              fontSize: 16,
                            ),
                          ),
                        ),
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
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {},
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              color: PBMCTheme.textSecondary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            value.isEmpty ? 'Not specified' : value,
                            style: TextStyle(
                              fontSize: 16,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? PBMCTheme.textPrimary
                                  : const Color(0xFF2A1E33),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchField(
    String label,
    bool value,
    ValueChanged<bool> onChanged, {
    required IconData icon,
    required bool isEditing,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: PBMCTheme.secondaryColor),
          ),
          SizedBox(width: 16),
          Expanded(
            child: isEditing
                ? SwitchListTile(
                    title: Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? PBMCTheme.textPrimary
                            : const Color(0xFF2A1E33),
                      ),
                    ),
                    value: value,
                    onChanged: onChanged,
                    contentPadding: EdgeInsets.zero,
                    activeColor: PBMCTheme.primaryColor,
                  )
                : Container(
                    padding: EdgeInsets.symmetric(vertical: 12),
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
                                color: PBMCTheme.textSecondary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              value ? 'Yes' : 'No',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? PBMCTheme.textPrimary
                                    : const Color(0xFF2A1E33),
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: value,
                          onChanged: null,
                          activeColor: PBMCTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(left: 8, top: 16, bottom: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: PBMCTheme.primaryColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: PBMCTheme.primaryColor),
          ),
          SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).brightness == Brightness.dark
                  ? PBMCTheme.textPrimary
                  : const Color(0xFF2A1E33),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: PBMCTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: PBMCTheme.primaryColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: children.map((child) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: child,
                ),
                if (child != children.last)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: PBMCTheme.accentColor.withOpacity(0.1),
                    indent: 16,
                    endIndent: 16,
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  // Widget _buildLogoutCard() {
  //   return GestureDetector(
  //     onTap: _logout,
  //     child: Container(
  //       decoration: BoxDecoration(
  //         color: PBMCTheme.cardColor,
  //         borderRadius: BorderRadius.circular(16),
  //         boxShadow: [
  //           BoxShadow(
  //             color: Colors.black.withOpacity(0.05),
  //             blurRadius: 10,
  //             offset: Offset(0, 4),
  //           ),
  //         ],
  //         border: Border.all(
  //           color: PBMCTheme.errorColor.withOpacity(0.1),
  //           width: 1,
  //         ),
  //       ),
  //       padding: EdgeInsets.all(16),
  //       child: Row(
  //         children: [
  //           Container(
  //             padding: EdgeInsets.all(10),
  //             decoration: BoxDecoration(
  //               color: PBMCTheme.errorColor.withOpacity(0.1),
  //               shape: BoxShape.circle,
  //             ),
  //             child: Icon(Icons.logout, size: 20, color: PBMCTheme.errorColor),
  //           ),
  //           SizedBox(width: 16),
  //           Expanded(
  //             child: Text(
  //               'Logout',
  //               style: TextStyle(
  //                 fontSize: 16,
  //                 fontWeight: FontWeight.w500,
  //                 color: PBMCTheme.errorColor,
  //               ),
  //             ),
  //           ),
  //           Icon(Icons.chevron_right, color: PBMCTheme.errorColor),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  int _calculatePostpartumDays() {
    if (_deliveryDateController.text.isEmpty) return 0;
    try {
      final deliveryDate = DateFormat(
        'yyyy-MM-dd',
      ).parse(_deliveryDateController.text);
      return DateTime.now().difference(deliveryDate).inDays;
    } catch (e) {
      return 0;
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
  Widget build(BuildContext context) {
    final postpartumDays = _calculatePostpartumDays();
    final age = _calculateAge();

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? PBMCTheme.cardColor
          : Colors.white,
      body: PBMCTheme.buildBackground(
        child: Stack(
          children: [
            CustomScrollView(
              physics: BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: 290,
                  pinned: true,
                  backgroundColor: PBMCTheme.primaryColor,
                  automaticallyImplyLeading: false,
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.pin,
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            PBMCTheme.primaryColor,
                            PBMCTheme.primaryColor.withOpacity(0.8),
                          ],
                        ),
                      ),
                      child: SafeArea(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(height: 10),
                            _buildProfileImage(),
                            SizedBox(height: 12),
                            Text(
                              _nameController.text.isEmpty
                                  ? 'Mother'
                                  : _nameController.text,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (postpartumDays > 0)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '$postpartumDays days Postpartum',
                                      style: TextStyle(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black87,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                if (postpartumDays > 0 &&
                                    _bloodTypeController.text.isNotEmpty)
                                  SizedBox(width: 8),
                                if (_bloodTypeController.text.isNotEmpty)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _bloodTypeController.text,
                                      style: TextStyle(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black87,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(
                        _isEditing ? Icons.close : Icons.edit,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() => _isEditing = !_isEditing);
                      },
                    ),
                  ],
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 20,
                      left: 20,
                      right: 20,
                      bottom: 100,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Personal Information Section
                          _buildSectionHeader(
                            'Personal Information',
                            Icons.person_outline,
                          ),
                          SizedBox(height: 12),
                          _buildEditableCard(
                            children: [
                              _buildEditableField(
                                'Full Name',
                                _nameController,
                                icon: Icons.person,
                                isEditing: _isEditing,
                              ),
                              _buildEditableField(
                                'Date of Birth',
                                _dobController,
                                icon: Icons.cake,
                                isEditing: _isEditing,
                                isDateField: true,
                              ),
                              _buildDropdownField(
                                'Blood Type',
                                _bloodTypes,
                                _bloodTypeController.text,
                                (value) =>
                                    _bloodTypeController.text = value ?? '',
                                icon: Icons.bloodtype,
                                isEditing: _isEditing,
                              ),
                            ],
                          ),
                          SizedBox(height: 24),

                          // Delivery Information Section
                          _buildSectionHeader(
                            'Delivery Information',
                            Icons.child_care,
                          ),
                          SizedBox(height: 12),
                          _buildEditableCard(
                            children: [
                              _buildEditableField(
                                'Delivery Date',
                                _deliveryDateController,
                                icon: Icons.event,
                                isEditing: _isEditing,
                                isDateField: true,
                              ),
                              _buildDropdownField(
                                'Delivery Type',
                                _deliveryTypes,
                                _deliveryType,
                                (value) => setState(
                                  () => _deliveryType = value ?? 'Vaginal',
                                ),
                                icon: Icons.delivery_dining,
                                isEditing: _isEditing,
                              ),
                              _buildDropdownField(
                                'Feeding Method',
                                _feedingMethods,
                                _feedingMethod,
                                (value) => setState(
                                  () =>
                                      _feedingMethod = value ?? 'Breastfeeding',
                                ),
                                icon: Icons.fastfood,
                                isEditing: _isEditing,
                              ),
                              _buildSwitchField(
                                'Had Complications',
                                _hasComplications,
                                (value) =>
                                    setState(() => _hasComplications = value),
                                icon: Icons.warning_amber,
                                isEditing: _isEditing,
                              ),
                            ],
                          ),
                          SizedBox(height: 24),

                          // Health Metrics Section
                          _buildSectionHeader(
                            'Health Metrics',
                            Icons.monitor_heart_outlined,
                          ),
                          SizedBox(height: 12),
                          _buildEditableCard(
                            children: [
                              _buildEditableField(
                                'Height (feet)',
                                _heightController,
                                icon: Icons.height,
                                isEditing: _isEditing,
                                keyboardType: TextInputType.number,
                                validator: (value) =>
                                    _validateNumber(value, 'Height'),
                              ),
                              _buildEditableField(
                                'Pre-Pregnancy Weight (kg)',
                                _prePregnancyWeightController,
                                icon: Icons.line_weight,
                                isEditing: _isEditing,
                                keyboardType: TextInputType.number,
                                validator: (value) =>
                                    _validateNumber(value, 'Weight'),
                              ),
                              _buildEditableField(
                                'Current Weight (kg)',
                                _currentWeightController,
                                icon: Icons.line_weight,
                                isEditing: _isEditing,
                                keyboardType: TextInputType.number,
                                validator: (value) =>
                                    _validateNumber(value, 'Weight'),
                              ),
                            ],
                          ),
                          SizedBox(height: 24),

                          // // Logout Button Section
                          // _buildSectionHeader(
                          //   'Account',
                          //   Icons.account_circle_outlined,
                          // ),
                          // SizedBox(height: 12),
                          // _buildLogoutCard(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: _buildSaveButton(),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.4),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(PBMCTheme.primaryColor),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
