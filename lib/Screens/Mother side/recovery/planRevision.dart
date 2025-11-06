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
  final String planId;

  const MotherPlanRevisionScreen({
    super.key,
    required this.nutritionistId,
    required this.planId,
  });

  @override
  State<MotherPlanRevisionScreen> createState() =>
      _MotherPlanRevisionScreenState();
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

    debugPrint('🟣 MotherPlanRevisionScreen init');
    debugPrint('   ➜ nutritionistId (passed in): ${widget.nutritionistId}');
    debugPrint('   ➜ planId: ${widget.planId}');
  }

  @override
  void dispose() {
    _animationController.dispose();
    _textFieldFocus.dispose();
    _revisionTextController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    debugPrint('📎 Opening file picker...');
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true, // ensure bytes
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() => _selectedFile = result.files.first);
      debugPrint(
        '✅ File selected: name=${_selectedFile!.name} '
        'bytes=${_selectedFile!.bytes != null} path=${_selectedFile!.path}',
      );
    } else {
      debugPrint('ℹ️ No file selected.');
    }
  }

  Future<void> _submitRevision() async {
    if (!_formKey.currentState!.validate()) {
      debugPrint('❗ Form invalid — abort submit');
      return;
    }
    if (_revisionTextController.text.trim().isEmpty && _selectedFile == null) {
      debugPrint('❗ Both text and file are empty — abort submit');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please type details or attach a file')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    debugPrint('🚀 Submitting revision request...');

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");
      final motherId = user.uid;
      debugPrint('👩 Mother UID: $motherId');

      final motherSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      final motherData = motherSnapshot.data() as Map<String, dynamic>?;
      final motherName =
          (motherData != null &&
              motherData.containsKey('firstName') &&
              motherData.containsKey('lastName'))
          ? '${motherData['firstName']} ${motherData['lastName']}'
          : 'Mother';
      debugPrint('👩 Mother Name: $motherName');

      String? fileUrl;
      if (_selectedFile != null) {
        try {
          final fileName =
              'revision_${DateTime.now().millisecondsSinceEpoch}_${_selectedFile!.name}';
          final uri = Uri.parse(
            'https://api.cloudinary.com/v1_1/dnxnnhrag/auto/upload',
          );

          debugPrint('☁️ Uploading to Cloudinary: $fileName');
          final request = http.MultipartRequest('POST', uri)
            ..fields['upload_preset'] = 'pbmc_unsigned'
            ..fields['folder'] = 'revisions-plan';

          if (_selectedFile!.bytes != null) {
            request.files.add(
              http.MultipartFile.fromBytes(
                'file',
                _selectedFile!.bytes!,
                filename: fileName,
              ),
            );
            debugPrint('   ➜ Using in-memory bytes');
          } else if (_selectedFile!.path != null) {
            request.files.add(
              await http.MultipartFile.fromPath(
                'file',
                _selectedFile!.path!,
                filename: fileName,
              ),
            );
            debugPrint('   ➜ Using file path');
          } else {
            debugPrint('   ⚠️ No bytes or path — skipping upload');
          }

          if (request.files.isNotEmpty) {
            final response = await request.send();
            final body = await response.stream.bytesToString();

            if (response.statusCode == 200) {
              final jsonData = json.decode(body);
              fileUrl = jsonData['secure_url'];
              debugPrint('✅ Cloudinary uploaded: $fileUrl');
            } else {
              debugPrint('❌ Cloudinary failed (${response.statusCode}): $body');
            }
          }
        } catch (e) {
          debugPrint('❌ Cloudinary upload error: $e');
        }
      } else {
        debugPrint('ℹ️ No file attached — proceeding without upload');
      }

      final planDoc = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .doc(widget.planId)
          .get();
      final planData = planDoc.data();
      final planTitle = planData?['planTitle'] ?? 'Recovery Plan';
      debugPrint('📄 Plan title resolved: $planTitle');

      // WRITE: include both single id and ids array
      debugPrint('🔥 Attempting to create revision request...');
      final revisionRef = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .add({
            'motherId': motherId,
            'motherName': motherName,
            'nutritionistId': widget.nutritionistId, // keep legacy single field
            'nutritionistIds': [
              widget.nutritionistId,
            ], // NEW array for robust queries
            'planId': widget.planId,
            'planTitle': planTitle,
            'revisionText': _revisionTextController.text.trim(),
            'revisionFileUrl': fileUrl,
            'status': 'pending',
            'timestamp': FieldValue.serverTimestamp(),
          });

      debugPrint('✅ Revision document created with ID: ${revisionRef.id}');
      debugPrint(
        '📤 Request Data Sent: nutritionistId=${widget.nutritionistId}, '
        'planId=${widget.planId}, hasFile=${fileUrl != null}, '
        'textLen=${_revisionTextController.text.length}',
      );

      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': widget.nutritionistId,
        'senderId': motherId,
        'senderName': motherName,
        'type': 'plan_revision',
        'title': 'New Plan Revision Request',
        'message': 'A revision was requested for $planTitle',
        'planId': widget.planId,
        'revisionId': revisionRef.id,
        'read': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint('🔔 Notification created successfully.');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Revision request sent to nutritionist'),
          backgroundColor: PBMCTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      _revisionTextController.clear();
      setState(() => _selectedFile = null);
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('❌ ERROR WHILE SUBMITTING REVISION: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting: $e'),
            backgroundColor: PBMCTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text(
          'Plan Revision Request',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: PBMCTheme.primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: PBMCTheme.buildBackground(
        child: AnimatedBuilder(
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
      ),
    );
  }

  Widget _buildLoadingState() => Center(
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
          style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 16),
        ),
      ],
    ),
  );

  Widget _buildHeaderSection() => Column(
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
        style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14),
      ),
    ],
  );

  Widget _buildRevisionTextField() => Column(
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
            borderSide: BorderSide(color: PBMCTheme.primaryColor, width: 1.5),
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
        style: TextStyle(color: PBMCTheme.textPrimary),
        validator: (value) => (value == null || value.isEmpty)
            ? 'Please describe your requested changes'
            : null,
      ),
    ],
  );

  Widget _buildFileAttachmentSection() => Column(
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
              Icon(Icons.attach_file, color: PBMCTheme.primaryColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _selectedFile?.name ?? 'Attach PDF, JPG, or PNG',
                  style: TextStyle(
                    color: _selectedFile != null
                        ? PBMCTheme.textPrimary
                        : PBMCTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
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
            Icon(Icons.check_circle, color: PBMCTheme.successColor, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _selectedFile!.name,
                style: TextStyle(color: PBMCTheme.textPrimary, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() => _selectedFile = null),
              child: Icon(Icons.close, color: PBMCTheme.errorColor, size: 16),
            ),
          ],
        ),
      ],
    ],
  );

  Widget _buildSubmitButton() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _isSubmitting ? null : _submitRevision,
      style: ElevatedButton.styleFrom(
        backgroundColor: PBMCTheme.primaryColor,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
