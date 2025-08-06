import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/Screens/Mother side/Therapy/payment.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:path/path.dart' as path;

class UploadPrescriptionScreen extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  final String doctorId;
  final String motherId;
  final String method;
  final String day;
  final String timeSlot;
  final int doctorFee;

  const UploadPrescriptionScreen({
    required this.bookingData,
    required this.doctorId,
    required this.motherId,
    required this.method,
    required this.day,
    required this.timeSlot,
    required this.doctorFee,
    Key? key,
  }) : super(key: key);

  @override
  State<UploadPrescriptionScreen> createState() => _UploadPrescriptionScreenState();
}

class _UploadPrescriptionScreenState extends State<UploadPrescriptionScreen> {
  File? _file;
  Uint8List? _webFile;
  String? _fileName;
  bool _isUploading = false;

  String get apiBaseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    return 'http://192.168.1.2:5000';
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _fileName = result.files.first.name;
          if (kIsWeb) {
            _webFile = result.files.first.bytes!;
          } else {
            _file = File(result.files.first.path!);
          }
        });
      }
    } catch (e) {
      _showErrorSnackbar("Error selecting file: ${e.toString()}");
    }
  }

  Future<void> _uploadPrescription() async {
    if (_fileName == null) {
      _goToPayment();
      return;
    }

    setState(() => _isUploading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) throw Exception('Authentication token missing');

      final uri = Uri.parse('$apiBaseUrl/api/therapy/upload-prescription');

      final request = http.MultipartRequest('POST', uri) // 🔁 Use PATCH not POST
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['sessionId'] = widget.bookingData['_id']
        ..fields['doctorId'] = widget.doctorId
        ..fields['motherId'] = widget.motherId;

      if (kIsWeb && _webFile != null) {
        final mimeType = lookupMimeType(_fileName!) ?? 'application/octet-stream';
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          _webFile!,
          filename: _fileName,
          contentType: MediaType.parse(mimeType),
        ));
      } else if (_file != null) {
        request.files.add(await http.MultipartFile.fromPath('file', _file!.path));
      }

      final response = await request.send();
      final res = await http.Response.fromStream(response);

      if (res.statusCode == 200) {
        _showSuccessDialog();
      } else {
        throw Exception('Upload failed: ${res.body}');
      }
    } catch (e) {
      _showErrorSnackbar("Error uploading prescription: ${e.toString()}");
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PBMCTheme.successColor.withOpacity(0.1),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: PBMCTheme.successColor,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Upload Successful",
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Your prescription has been uploaded successfully.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _goToPayment();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Continue",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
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
  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: PBMCTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _goToPayment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          bookingData: widget.bookingData,
          prescriptionFile: _file,
          doctorId: widget.doctorId,
          motherId: widget.motherId,
          method: widget.method,
          day: widget.day,
          timeSlot: widget.timeSlot,
          doctorFee: widget.doctorFee,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: Text("Upload Prescription",
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: PBMCTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Information Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: PBMCTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: PBMCTheme.primaryColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: PBMCTheme.primaryColor,
                      size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Uploading a prescription helps your doctor provide better care",
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Upload Section
            Text(
              "Upload Prescription (Optional)",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Supported formats: JPG, PNG, PDF (Max 5MB)",
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),

            // Upload Card
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _fileName == null
                      ? PBMCTheme.cardColor
                      : PBMCTheme.successColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _fileName == null
                        ? PBMCTheme.primaryColor.withOpacity(0.3)
                        : PBMCTheme.successColor.withOpacity(0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _fileName == null
                            ? PBMCTheme.primaryColor.withOpacity(0.1)
                            : PBMCTheme.successColor.withOpacity(0.2),
                      ),
                      child: Icon(
                        _fileName == null
                            ? Icons.cloud_upload_outlined
                            : Icons.check_circle_outline,
                        size: 36,
                        color: _fileName == null
                            ? PBMCTheme.primaryColor
                            : PBMCTheme.successColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _fileName == null ? "Select File to Upload" : "File Selected",
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    if (_fileName != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _fileName!,
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // File Preview Section
            if (_fileName != null) ...[
              const SizedBox(height: 24),
              Text(
                "Preview:",
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _fileName!.toLowerCase().endsWith(".pdf")
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.picture_as_pdf,
                          size: 60,
                          color: Colors.red),
                      const SizedBox(height: 12),
                      Text(
                        path.basename(_fileName!),
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                      : kIsWeb
                      ? Image.memory(_webFile!, fit: BoxFit.cover)
                      : Image.file(_file!, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    _file = null;
                    _webFile = null;
                    _fileName = null;
                  }),
                  icon: Icon(Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 20),
                  label: Text(
                    "Remove File",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 40),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _goToPayment,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(
                        color: PBMCTheme.primaryColor,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      "Skip",
                      style: TextStyle(
                        color: PBMCTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isUploading ? null : _uploadPrescription,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
                    ),
                    child: _isUploading
                        ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                        : Text(
                      "Continue",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}