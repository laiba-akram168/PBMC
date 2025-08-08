import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MotherPlanRevisionScreen extends StatefulWidget {
  final String nutritionistId;

  const MotherPlanRevisionScreen({super.key, required this.nutritionistId});

  @override
  State<MotherPlanRevisionScreen> createState() => _MotherPlanRevisionScreenState();
}

class _MotherPlanRevisionScreenState extends State<MotherPlanRevisionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _revisionTextController = TextEditingController();

  PlatformFile? _selectedFile;
  bool _isSubmitting = false;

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

        // ✅ Cloudinary upload
        final uri = Uri.parse('https://api.cloudinary.com/v1_1/dnxnnhrag/raw/upload'); // Use `raw` for all file types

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

      // ✅ Firestore entry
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
        const SnackBar(content: Text('Revision submitted successfully!')),
      );

      _revisionTextController.clear();
      setState(() => _selectedFile = null);
    } catch (e) {
      debugPrint("Submission error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting: $e')),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Submit Plan Revision")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isSubmitting
            ? const Center(child: CircularProgressIndicator())
            : Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text("Enter your revision request:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _revisionTextController,
                decoration: const InputDecoration(
                  hintText: 'E.g., Please adjust portion size...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 5,
                validator: (value) => value == null || value.isEmpty ? 'Please enter your message' : null,
              ),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file),
                label: const Text("Attach File (Optional)"),
              ),
              if (_selectedFile != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text("Selected: ${_selectedFile!.name}", style: const TextStyle(fontStyle: FontStyle.italic)),
                ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _submitRevision,
                style: ElevatedButton.styleFrom(backgroundColor: PBMCTheme.primaryColor),
                child: const Text('Submit Revision'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
