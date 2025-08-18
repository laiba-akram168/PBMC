import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../constants/pbmc_theme.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final String appointmentId;
  const PrescriptionUploadScreen({super.key, required this.appointmentId});

  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  Uint8List? _bytes; String? _name; String? _url; bool _uploading=false;
  final _notes = TextEditingController();

  @override
  void dispose(){_notes.dispose();super.dispose();}

  Future<void> _pick() async {
    final res = await FilePicker.platform.pickFiles(withData: true, allowedExtensions: ['pdf','jpg','jpeg','png'], type: FileType.custom);
    if (res != null && res.files.isNotEmpty) {
      setState(() { _bytes = res.files.first.bytes; _name = res.files.first.name; _url = null; });
    }
  }

  Future<void> _upload() async {
    if (_bytes == null) return;
    setState(()=>_uploading=true);
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/ddanhevqe/auto/upload');
      final req = http.MultipartRequest('POST', uri);
      req.fields['upload_preset'] = 'pbmc_unsigned';
      req.fields['folder'] = 'therapy/prescriptions';
      req.files.add(http.MultipartFile.fromBytes('file', _bytes!, filename: _name ?? 'rx.pdf',
          contentType: MediaType.parse(lookupMimeType(_name ?? 'rx.pdf') ?? 'application/octet-stream')));
      final resp = await http.Response.fromStream(await req.send());
      if (resp.statusCode == 200) {
        final url = RegExp(r'"secure_url":"([^"]+)"').firstMatch(resp.body)?.group(1)?.replaceAll(r'\/', '/');
        setState(()=>_url = url);
      } else {
        _toast('Upload failed: ${resp.statusCode}');
      }
    } catch (e) {
      _toast('Upload error: $e');
    } finally { if(mounted) setState(()=>_uploading=false); }
  }

  Future<void> _save() async {
    if (_url == null) { _toast('Please upload a file first'); return; }
    final appt = FirebaseFirestore.instance.collection('appointments').doc(widget.appointmentId);
    await appt.update({
      'prescriptionUrl': _url,
      'prescriptionNotes': _notes.text.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    // Optional notify mother:
    final snap = await appt.get();
    final m = (snap.data()??{}) as Map<String,dynamic>;
    final motherId = (m['motherId']??'').toString();
    if (motherId.isNotEmpty) {
      await FirebaseFirestore.instance.collection('notifications').add({
        'toUser': motherId,
        'title': 'Prescription Uploaded',
        'body': 'Your doctor uploaded a prescription for your session.',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    }
    if (!mounted) return;
    _toast('Prescription saved.');
    Navigator.pop(context);
  }

  void _toast(String m){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Prescription'), backgroundColor: PBMCTheme.cardColor),
      body: PBMCTheme.buildBackground(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.attach_file), label: const Text('Pick File')),
            if (_name != null) Padding(padding: const EdgeInsets.only(top:8), child: Text(_name!, style: const TextStyle(color: Colors.white))),
            if (_uploading) const Padding(padding: EdgeInsets.only(top:8), child: LinearProgressIndicator()),
            if (_bytes != null && !_uploading && _url == null) Padding(
              padding: const EdgeInsets.only(top:8),
              child: ElevatedButton(onPressed: _upload, child: const Text('Upload')),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notes,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Prescription notes...',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true, fillColor: Colors.white.withOpacity(0.1),
                border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const Spacer(),
            SizedBox(width: double.infinity, child:
            ElevatedButton(onPressed: _save, child: const Text('Save')))
          ]),
        ),
      ),
    );
  }
}
