// PrescriptionUploadScreen.dart
import 'dart:io' show File;
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final String appointmentId;
  const PrescriptionUploadScreen({super.key, required this.appointmentId});

  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  PlatformFile? _picked;
  Uint8List? _bytes;                  // web / memory
  final _notes = TextEditingController();
  bool _saving = false;

  Future<void> _pick() async {
    final res = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf','png','jpg','jpeg'],
    );
    if (res == null || res.files.isEmpty) return;
    setState(() {
      _picked = res.files.first;
      _bytes = _picked!.bytes;        // will be null on mobile, but we still have path there
    });
  }

  String _guessContentType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<void> _submit() async {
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

      // Load appointment to fetch doctorId/motherId (handy for rules & listing)
      final apptRef = FirebaseFirestore.instance.collection('appointments').doc(widget.appointmentId);
      final apptSnap = await apptRef.get();
      if (!apptSnap.exists) {
        _toast('Appointment not found.');
        return;
      }
      final appt = apptSnap.data() as Map<String, dynamic>;
      final doctorId = (appt['doctorId'] ?? '').toString();
      final motherId = (appt['motherId'] ?? '').toString();

      // 1) Upload file (optional)
      String? storagePath;
      String? downloadUrl;
      String? fileName;
      int? fileSize;
      String? contentType;

      if (_picked != null) {
        fileName = _picked!.name;
        fileSize = _picked!.size;
        contentType = _guessContentType(fileName);

        final ts = DateTime.now().millisecondsSinceEpoch;
        storagePath = 'prescriptions/${widget.appointmentId}/$ts-$fileName';

        final ref = FirebaseStorage.instance.ref(storagePath);
        if (kIsWeb || _bytes != null) {
          await ref.putData(_bytes!, SettableMetadata(contentType: contentType));
        } else {
          final path = _picked!.path!;
          await ref.putFile(File(path), SettableMetadata(contentType: contentType));
        }
        downloadUrl = await ref.getDownloadURL();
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
        'storagePath': storagePath,
        'downloadUrl': downloadUrl,
        'notes': _notes.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
        'visibleToMother': true, // toggle if you want to keep it private
      });

      // 3) Mark appointment as having a prescription (so your list can update)
      await apptRef.update({
        'prescriptionUploaded': true,
        'status': appt['status'] == 'scheduled' || appt['status'] == 'paid' ? 'completed' : appt['status'],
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
