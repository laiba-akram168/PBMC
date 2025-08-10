import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/constants/pbmc_theme.dart';
import 'dart:convert';

class MotherPlanRevisionScreen extends StatefulWidget {
  final String nutritionistId;

  const MotherPlanRevisionScreen({super.key, required this.nutritionistId});

  @override
  State<MotherPlanRevisionScreen> createState() => _MotherPlanRevisionScreenState();
}

class _MotherPlanRevisionScreenState extends State<MotherPlanRevisionScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _revisionTextController = TextEditingController();
  final FocusNode _textFieldFocus = FocusNode();

  PlatformFile? _selectedFile;
  bool _isSubmitting = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _textFieldFocus.dispose();
    _revisionTextController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _submitRevision() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final motherId = user.uid;

      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      final motherData = motherSnapshot.data() as Map<String, dynamic>?;
      final motherName = (motherData != null &&
          motherData.containsKey('firstName') &&
          motherData.containsKey('lastName'))
          ? '${motherData['firstName']} ${motherData['lastName']}'
          : 'Mother';

      String? fileUrl;

      if (_selectedFile != null) {
        final bytes = _selectedFile!.bytes!;
        final fileName =
            'revision_${DateTime.now().millisecondsSinceEpoch}_${_selectedFile!.name}';

        final uri = Uri.parse('https://api.cloudinary.com/v1_1/dnxnnhrag/raw/upload');

        final request = http.MultipartRequest('POST', uri)
          ..fields['upload_preset'] = 'pbmc_unsigned'
          ..fields['folder'] = 'revisions-plan'
          ..files.add(http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: fileName,
          ));

        final response = await request.send();

        if (response.statusCode == 200) {
          final responseBody = await response.stream.bytesToString();
          final jsonData = json.decode(responseBody);
          fileUrl = jsonData['secure_url'];
        } else {
          final errorText = await response.stream.bytesToString();
          throw Exception("Cloudinary upload failed: $errorText");
        }
      }

      await FirebaseFirestore.instance.collection('plan_revisions').add({
        'motherId': motherId,
        'motherName': motherName,
        'nutritionistId': widget.nutritionistId,
        'revisionText': _revisionTextController.text.trim(),
        'revisionFileUrl': fileUrl,
        'status': 'pending',
        'timestamp': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Revision submitted successfully!'),
          backgroundColor: PBMCTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      _revisionTextController.clear();
      setState(() => _selectedFile = null);
    } catch (e) {
      debugPrint("Submission error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting: ${e.toString()}'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Plan Revision Request', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: PBMCTheme.primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: PBMCTheme.buildBackground(
        child:AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: _isSubmitting
                    ? _buildLoadingState()
                    : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderSection(),
                      const SizedBox(height: 24),
                      _buildRevisionTextField(),
                      const SizedBox(height: 20),
                      _buildFileAttachmentSection(),
                      const Spacer(),
                      _buildSubmitButton(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    )
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(PBMCTheme.primaryColor),
            strokeWidth: 3,
          ),
          const SizedBox(height: 20),
          Text(
            'Submitting your revision...',
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Request Plan Changes',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Please describe the changes you need for your recovery plan',
          style: TextStyle(
            color: PBMCTheme.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildRevisionTextField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Revision Details*',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _revisionTextController,
          focusNode: _textFieldFocus,
          maxLines: 6,
          minLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            hintText: 'Describe exactly what changes you need...',
            hintStyle: TextStyle(color: PBMCTheme.textSecondary.withOpacity(0.6)),
            filled: true,
            fillColor: PBMCTheme.cardColor.withOpacity(0.8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: PBMCTheme.primaryColor,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
          style: TextStyle(color: PBMCTheme.textPrimary),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please describe your requested changes';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildFileAttachmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Supporting Documents (Optional)',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PBMCTheme.cardColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: PBMCTheme.primaryColor.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attach_file,
                  color: PBMCTheme.primaryColor,
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedFile?.name ?? 'Attach PDF, JPG, or PNG',
                  style: TextStyle(
                    color: _selectedFile != null
                        ? PBMCTheme.textPrimary
                        : PBMCTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_selectedFile != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.check_circle,
                color: PBMCTheme.successColor,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _selectedFile!.name,
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _selectedFile = null),
                child: Icon(
                  Icons.close,
                  color: PBMCTheme.errorColor,
                  size: 16,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _submitRevision,
        style: ElevatedButton.styleFrom(
          backgroundColor: PBMCTheme.primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
        ),
        child: const Text(
          'SUBMIT REVISION REQUEST',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}