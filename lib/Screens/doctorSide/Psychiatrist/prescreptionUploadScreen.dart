import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:file_picker/file_picker.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final Map<String, dynamic> sessionData;

  const PrescriptionUploadScreen({super.key, required this.sessionData});

  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  PlatformFile? _selectedFile;
  bool _isUploading = false;
  bool _uploadSuccess = false;
  final TextEditingController _notesController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Prescription', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
      ),
        body: PBMCTheme.buildBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            _buildSessionInfo(),
            const SizedBox(height: 24),
            _buildPrescriptionForm(),
            const SizedBox(height: 32),
            _buildUploadButton(),
          ],
        ),
      ),
    )
    );
  }

  Widget _buildSessionInfo() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: PBMCTheme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('Mother', widget.sessionData['motherName']),
            _buildInfoRow('Date', widget.sessionData['date'] ?? 'N/A'),
            _buildInfoRow('Duration', _formatDuration(widget.sessionData['duration'] ?? 0)),
            _buildInfoRow('Mode', widget.sessionData['mode'] ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: PBMCTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prescription Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: PBMCTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _notesController,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: 'Session Notes',
            hintText: 'Enter your clinical notes and recommendations...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Upload Prescription',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: PBMCTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _selectFile,
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(
                color: PBMCTheme.primaryColor.withOpacity(0.3),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
            ),
            child: _selectedFile == null
                ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_upload,
                  size: 48,
                  color: PBMCTheme.primaryColor.withOpacity(0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap to select PDF or Image',
                  style: TextStyle(
                    color: PBMCTheme.textSecondary,
                  ),
                ),
              ],
            )
                : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    Icons.insert_drive_file,
                    size: 48,
                    color: PBMCTheme.primaryColor,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedFile!.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  Text(
                    '${(_selectedFile!.size / 1024).toStringAsFixed(2)} KB',
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_selectedFile != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _selectedFile = null),
              child: Text(
                'Remove File',
                style: TextStyle(color: PBMCTheme.errorColor),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildUploadButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isUploading || (_selectedFile == null && _notesController.text.isEmpty)
            ? null
            : _uploadPrescription,
        style: ElevatedButton.styleFrom(
          backgroundColor: PBMCTheme.primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isUploading
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
          _uploadSuccess ? 'Uploaded Successfully!' : 'Upload Prescription',
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).floor();
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _selectFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _uploadPrescription() async {
    if (_selectedFile == null && _notesController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please add notes or upload a prescription file'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      // Simulate upload delay
      await Future.delayed(const Duration(seconds: 2));

      // TODO: Implement actual upload logic to Cloudinary
      // 1. Upload file if selected
      // 2. Save notes and file URL to database

      setState(() {
        _isUploading = false;
        _uploadSuccess = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Prescription uploaded successfully'),
          backgroundColor: PBMCTheme.successColor,
        ),
      );

      // Navigate back after delay
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }
}