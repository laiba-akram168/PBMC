// PrescriptionUploadScreen.dart
import 'dart:convert';
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final String appointmentId;
  const PrescriptionUploadScreen({super.key, required this.appointmentId});

  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

const String kCloudinaryCloudName    = 'dnxnnhrag';
const String kCloudinaryUploadPreset = 'pbmc_unsigned';

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  PlatformFile? _picked;
  Uint8List? _bytes; // web / memory
  final _notes = TextEditingController();
  bool _saving = false;

  Future<void> _pick() async {
    final res = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );
    if (res == null || res.files.isEmpty) return;
    setState(() {
      _picked = res.files.first;
      _bytes = _picked!.bytes; // on mobile this is often null; path will be used
    });
  }

  String _guessContentType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<({String url, String publicId, String? format, int? bytes})> _uploadToCloudinary({
    required PlatformFile picked,
    required Uint8List? bytes,
    required String folder,
  }) async {
    if (kCloudinaryCloudName == 'YOUR_CLOUD_NAME' ||
        kCloudinaryUploadPreset == 'YOUR_UNSIGNED_UPLOAD_PRESET') {
      throw Exception('Cloudinary config missing. Set kCloudinaryCloudName & kCloudinaryUploadPreset.');
    }

    // Endpoint: auto chooses resource_type (image/pdf/etc)
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$kCloudinaryCloudName/auto/upload');

    // ---- IMPORTANT: only unsigned-allowed fields ----
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = kCloudinaryUploadPreset
      ..fields['folder'] = folder
      ..fields['context'] = 'appointmentId=${widget.appointmentId}';
    // DO NOT send: use_filename, unique_filename, filename
    // (Cloudinary rejects them for unsigned uploads)

    // Optional: generate a clean public_id (no extension). Allowed in unsigned uploads.
    String base = picked.name;
    final dot = base.lastIndexOf('.');
    if (dot > 0) base = base.substring(0, dot);
    base = base.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_'); // sanitize
    final ts = DateTime.now().millisecondsSinceEpoch;
    final publicId = '${ts}_$base';
    req.fields['public_id'] = publicId;

    final contentType = _guessContentType(picked.name);
    final mediaType = MediaType.parse(contentType);

    if (kIsWeb || (bytes != null)) {
      final data = bytes ?? Uint8List(0);
      req.files.add(http.MultipartFile.fromBytes(
        'file',
        data,
        filename: picked.name,     // ok in the *file* part header
        contentType: mediaType,
      ));
    } else {
      final path = picked.path;
      if (path == null || path.isEmpty) {
        throw Exception('No file path available for upload.');
      }
      req.files.add(await http.MultipartFile.fromPath(
        'file',
        path,
        filename: picked.name,     // ok here too
        contentType: mediaType,
      ));
    }

    final streamed = await req.send();
    final respBody = await streamed.stream.bytesToString();
    if (streamed.statusCode ~/ 100 != 2) {
      throw Exception('Cloudinary upload failed (${streamed.statusCode}): $respBody');
    }

    final map = jsonDecode(respBody) as Map<String, dynamic>;
    final secureUrl = (map['secure_url'] ?? map['url'] ?? '').toString();
    final returnedPublicId = (map['public_id'] ?? '').toString();
    final format = (map['format'] ?? map['resource_type'] ?? '').toString();
    final bytesLen = (map['bytes'] is int) ? (map['bytes'] as int) : null;

    if (secureUrl.isEmpty || returnedPublicId.isEmpty) {
      throw Exception('Cloudinary response missing url/public_id: $respBody');
    }

    return (url: secureUrl, publicId: returnedPublicId, format: format.isEmpty ? null : format, bytes: bytesLen);
  }


  Future<void> _submit() async {
    // Require either a file or notes
    if ((_picked == null || (_bytes == null && (_picked?.path?.isEmpty ?? true))) &&
        _notes.text.trim().isEmpty) {
      _toast('Attach a file or write some notes.');
      return;
    }

    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _toast('Please sign in.');
        return;
      }

      // Load appointment (for doctorId / motherId)
      final apptRef = FirebaseFirestore.instance.collection('appointments').doc(widget.appointmentId);
      final apptSnap = await apptRef.get();
      if (!apptSnap.exists) {
        _toast('Appointment not found.');
        return;
      }
      final appt = apptSnap.data() as Map<String, dynamic>;
      final doctorId = (appt['doctorId'] ?? '').toString();
      final motherId = (appt['motherId'] ?? '').toString();

      // 1) Upload to Cloudinary (optional)
      String? fileUrl;
      String? publicId;
      String? fileName;
      int? fileSize;
      String? contentType;

      if (_picked != null) {
        fileName = _picked!.name;
        fileSize = _picked!.size;
        contentType = _guessContentType(fileName);

        // Put files inside a folder per appointment in your cloudinary account
        final folder = 'prescriptions/${widget.appointmentId}';

        final uploaded = await _uploadToCloudinary(
          picked: _picked!,
          bytes: _bytes,
          folder: folder,
        );

        fileUrl = uploaded.url;
        publicId = uploaded.publicId;
        // bytes (uploaded.bytes) available if you want to save it
      }

      // 2) Create prescription record under the appointment
      final docRef = apptRef.collection('prescriptions').doc();
      await docRef.set({
        'id': docRef.id,
        'appointmentId': widget.appointmentId,
        'doctorId': doctorId,
        'motherId': motherId,
        'fileName': fileName,
        'fileSize': fileSize,
        'contentType': contentType,
        // Cloudinary-specific fields
        'cloudinaryPublicId': publicId,
        'downloadUrl': fileUrl, // secure_url
        // (optional) keep for compatibility with prior schema
        'storagePath': publicId, // you can drop this if not used elsewhere
        'notes': _notes.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
        'visibleToMother': true,
      });

      // 3) Mark appointment as having a prescription
      final currentStatus = (appt['status'] ?? '').toString().toLowerCase();
      final newStatus = (currentStatus == 'scheduled' || currentStatus == 'paid')
          ? 'completed'
          : currentStatus;

      await apptRef.update({
        'prescriptionUploaded': true,
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _toast('Uploaded successfully.');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _toast('Failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Prescription / Notes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.attach_file),
            title: Text(_picked?.name ?? 'Attach PDF or Image'),
            subtitle: _picked == null ? const Text('Allowed: .pdf, .png, .jpg, .jpeg') : null,
            onTap: _saving ? null : _pick,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            tileColor: Colors.white.withOpacity(0.08),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Doctor notes (optional)',
              filled: true,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_upload),
            label: Text(_saving ? 'Uploading...' : 'Save'),
          ),
        ],
      ),
    );
  }
}
