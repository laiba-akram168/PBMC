import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/utils/push_notification_helper.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class CustomPlanUploadScreen extends StatefulWidget {
  final String requestId; // from recovery_requests
  final String motherId; // from the request
  final String nutritionistId;

  const CustomPlanUploadScreen({
    super.key,
    required this.requestId,
    required this.motherId,
    required this.nutritionistId,
  });

  @override
  State<CustomPlanUploadScreen> createState() => _CustomPlanUploadScreenState();
}

class _CustomPlanUploadScreenState extends State<CustomPlanUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // Mother header
  bool _loadingMother = true;
  String _motherName = 'Mother';
  String _motherImageUrl = '';

  // File + upload
  PlatformFile? _picked;
  bool _uploading = false;
  double _progress = 0.0;
  String? _error;

  // Cloudinary
  static const String cloudName = 'ddanhevqe';
  static const String unsignedUploadPreset = 'pbmc_unsigned';
  static const String folderName = 'custom recovery plan';

  @override
  void initState() {
    super.initState();
    _loadMother();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMother() async {
    try {
      Map<String, dynamic>? d;
      final mp = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(widget.motherId)
          .get();
      if (mp.exists) {
        d = mp.data();
      } else {
        final u = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.motherId)
            .get();
        if (u.exists) d = u.data();
      }

      if (d != null) {
        final f = (d['firstName'] ?? '').toString().trim();
        final l = (d['lastName'] ?? '').toString().trim();
        final composed = [f, l].where((x) => x.isNotEmpty).join(' ');
        setState(() {
          _motherName = composed.isNotEmpty
              ? composed
              : (d!['name'] ?? 'Mother');
          _motherImageUrl = (d?['imageUrl'] ?? '').toString();
          _loadingMother = false;
        });
      } else {
        setState(() => _loadingMother = false);
      }
    } catch (_) {
      setState(() => _loadingMother = false);
    }
  }

  Future<void> _pickFile() async {
    setState(() => _error = null);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _picked = result.files.single);
    }
  }

  Future<String?> _uploadToCloudinary(PlatformFile file) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/auto/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = unsignedUploadPreset
      ..fields['folder'] = folderName
      ..fields['public_id'] = file.name.split('.').first;

    http.MultipartFile multi;
    if (kIsWeb) {
      final Uint8List bytes = file.bytes!;
      multi = http.MultipartFile.fromBytes('file', bytes, filename: file.name);
    } else {
      multi = await http.MultipartFile.fromPath(
        'file',
        file.path!,
        filename: file.name,
      );
    }
    request.files.add(multi);

    setState(() {
      _uploading = true;
      _progress = 0.35;
    });

    try {
      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final url = _extract(resp.body, 'secure_url');
        if (url != null && url.isNotEmpty) {
          setState(() => _progress = 1.0);
          return url;
        } else {
          setState(() => _error = 'Upload succeeded but secure_url missing');
          return null;
        }
      } else {
        setState(
          () => _error = 'Cloudinary error: ${resp.statusCode} ${resp.body}',
        );
        return null;
      }
    } catch (e) {
      setState(() => _error = 'Upload failed: $e');
      return null;
    } finally {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) setState(() => _uploading = false);
    }
  }

  String? _extract(String json, String key) {
    final re = RegExp('"$key"\\s*:\\s*"([^"]+)"');
    final m = re.firstMatch(json);
    return m?.group(1);
  }

  Future<void> _save() async {
    if (_picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a plan file.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final url = await _uploadToCloudinary(_picked!);
    if (url == null) return;

    try {
      final planTitle = _titleCtrl.text.trim().isEmpty
          ? 'Custom Recovery Plan'
          : _titleCtrl.text.trim();

      // 1) Save plan
      await FirebaseFirestore.instance.collection('custom_recovery_plan').add({
        'requestId': widget.requestId,
        'motherId': widget.motherId,
        'nutritionistId': widget.nutritionistId,
        'title': planTitle,
        'notes': _notesCtrl.text.trim(),
        'planUrl': url,
        'status': 'completed', // plan status itself
        'createdAt': Timestamp.now(),
        'storage': 'cloudinary',
        'folder': folderName,
        'fileName': _picked!.name,
      });

      // 2) Flip the linked request to COMPLETED (your requirement)
      await FirebaseFirestore.instance
          .collection('recovery_requests')
          .doc(widget.requestId)
          .update({'status': 'completed', 'updatedAt': Timestamp.now()});

      // 📱 Send notifications to mother
      try {
        // Get nutritionist name
        final nutritionistDoc = await FirebaseFirestore.instance
            .collection('doctor-profiles')
            .doc(widget.nutritionistId)
            .get();
        final nutritionistData = nutritionistDoc.data();
        final nutritionistName =
            nutritionistData?['name'] ??
            nutritionistData?['fullName'] ??
            'Your Nutritionist';

        // Send plan uploaded notification
        await PushNotificationHelper.notifyMotherRecoveryPlanUploaded(
          motherId: widget.motherId,
          nutritionistName: nutritionistName,
          requestId: widget.requestId,
          planTitle: planTitle,
        );

        // Send status update notification
        await PushNotificationHelper.notifyMotherRecoveryStatus(
          motherId: widget.motherId,
          status: 'completed',
          nutritionistName: nutritionistName,
        );

        print('✅ Recovery plan notifications sent to mother');
      } catch (notifError) {
        print('⚠️ Failed to send notifications: $notifError');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Plan uploaded successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _error = 'Failed to save in Firestore: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pickedName = _picked?.name ?? 'No file selected';

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload Custom Plan',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            if (!_loadingMother)
              Text(
                _motherName,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
          ],
        ),
        centerTitle: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mother header
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PBMCTheme.motherDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PBMCTheme.motherTextSecondary.withOpacity(0.25),
                  ),
                ),
                child: Row(
                  children: [
                    if (_motherImageUrl.isNotEmpty)
                      CircleAvatar(
                        radius: 24,
                        backgroundImage: NetworkImage(_motherImageUrl),
                      )
                    else
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: PBMCTheme.motherPrimary.withOpacity(
                          0.12,
                        ),
                        child: Text(
                          _motherName.isNotEmpty
                              ? _motherName[0].toUpperCase()
                              : 'M',
                          style: TextStyle(
                            color: PBMCTheme.motherPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _loadingMother
                          ? Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: PBMCTheme.motherPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Loading mother info...',
                                  style: TextStyle(
                                    color: PBMCTheme.textSecondary,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _motherName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: PBMCTheme.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Recipient',
                                  style: TextStyle(
                                    color: PBMCTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Plan Title',
                        labelStyle: TextStyle(
                          color: PBMCTheme.motherTextPrimary.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherTextSecondary.withOpacity(
                              0.3,
                            ),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherTextSecondary.withOpacity(
                              0.3,
                            ),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherPrimary,
                            width: 2,
                          ),
                        ),
                      ),
                      style: const TextStyle(
                        color: PBMCTheme.motherTextPrimary,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Title required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Notes / Summary',
                        labelStyle: TextStyle(
                          color: PBMCTheme.motherTextPrimary.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherTextSecondary.withOpacity(
                              0.3,
                            ),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherTextSecondary.withOpacity(
                              0.3,
                            ),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: PBMCTheme.motherPrimary,
                            width: 2,
                          ),
                        ),
                      ),
                      maxLines: 5,
                      style: const TextStyle(
                        color: PBMCTheme.motherTextPrimary,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Notes required'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // File picker
              Text(
                'Plan File',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PBMCTheme.motherDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PBMCTheme.motherTextSecondary.withOpacity(0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Iconsax.document_upload),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        pickedName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: PBMCTheme.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: _uploading ? null : _pickFile,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: PBMCTheme.motherPrimary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Choose'),
                    ),
                  ],
                ),
              ),

              if (_uploading) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 6),
                Text(
                  'Uploading to Cloudinary…',
                  style: TextStyle(color: PBMCTheme.textSecondary),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: PBMCTheme.errorColor)),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _uploading ? null : _save,
                  icon: _uploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Iconsax.export_1),
                  label: Text(_uploading ? 'Uploading…' : 'Save Plan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.motherPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
