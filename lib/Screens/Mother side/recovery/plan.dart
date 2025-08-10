import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'CUSTOM.dart';


class NutritionistPlansScreen extends StatefulWidget {
  final Map<String, dynamic> doctorData;

  const NutritionistPlansScreen({super.key, required this.doctorData});

  @override
  State<NutritionistPlansScreen> createState() => _NutritionistPlansScreenState();
}

class _NutritionistPlansScreenState extends State<NutritionistPlansScreen> {
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = true;
  bool _isDownloading = false;
  bool _isEditing = false;
  double _downloadProgress = 0;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('recovery_plans')
          .where('doctorId', isEqualTo: widget.doctorData['uid'])
          .get();

      final data = snapshot.docs.map((doc) {
        final d = doc.data();
        return {
          'planId': d['planId'] ?? doc.id,
          'planTitle': d['planTitle'] ?? '',
          'fileName': d['fileName'] ?? '',
          'fileUrl': d['fileUrl'] ?? '',
          'fileType': d['fileType']?.toLowerCase() ?? '',
          'fileSize': d['fileSize'] ?? 0,
          'price': d['price'] ?? 0,
          'doctorName': d['doctorName'] ?? '',
          'createdAt': d['createdAt'],
        };
      }).toList();

      setState(() {
        _plans = data;
        _isLoading = false;
      });
    } catch (e) {
      print("❌ Error loading plans: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _purchasePlan(String planId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final motherId = user.uid;
      final nutritionistId = widget.doctorData['uid'];

      // Get plan data
      final selectedPlan = _plans.firstWhere((plan) => plan['planId'] == planId);
      final price = selectedPlan['price'] ?? 0;

      // 🔹 1. Store purchase in `purchased_plans`
      await FirebaseFirestore.instance.collection('purchased_plans').add({
        'motherId': motherId,
        'nutritionistId': nutritionistId,
        'nutritionistName': widget.doctorData['name'],
        'planId': selectedPlan['planId'],
        'planTitle': selectedPlan['planTitle'],
        'planDescription': '',
        'price': price,
        'Duration':selectedPlan['durationWeeks'],
        'fileName': selectedPlan['fileName'],
        'fileUrl': selectedPlan['fileUrl'],
        'status': 'completed',
        'timestamp': Timestamp.now(),
      });


      await FirebaseFirestore.instance
          .collection('doctor_earnings')
          .doc(nutritionistId)
          .collection('transactions')
          .add({
        'amount': price,
        'motherId': motherId,
        'planId': selectedPlan['planId'],
        'timestamp': Timestamp.now(),
        'status': 'completed',
      });


      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': motherId,
        'title': 'Recovery Plan Purchased',
        'message':
        'You successfully purchased the plan: ${selectedPlan['planTitle']}',
        'timestamp': Timestamp.now(),
        'read': false,
      });

      _showSuccessDialog();

    } catch (e) {
      debugPrint("❌ Purchase Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Purchase failed: $e")),
      );
    }
  }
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
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
              ),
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
                'Purchased!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.accentColor,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Your paln has been successfully saved.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: PBMCTheme.textSecondary,
                ),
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
  Future<void> _viewPlan(Map<String, dynamic> plan) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/${plan['fileName']}';
      final file = File(filePath);

      // Check if file already exists
      if (!await file.exists()) {
        // Download the file temporarily
        final dio = Dio();
        await dio.download(
          plan['fileUrl'],
          filePath,
          onReceiveProgress: (received, total) {
            if (total != -1) {
              setState(() {
                _downloadProgress = (received / total * 100);
              });
            }
          },
        );
      }

      // Close loading dialog
      Navigator.pop(context);

      // Open the file
      final result = await OpenFile.open(filePath);
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open file: ${result.message}')),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog if still open
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error viewing file: $e')),
      );
    }
  }

  Future<void> _downloadPlan(Map<String, dynamic> plan) async {
    try {
      // Check and request storage permissions
      if (!await _requestStoragePermissions()) {
        return;
      }

      // Get download directory
      final directory = Platform.isAndroid
          ? await getExternalStorageDirectory()
          : await getApplicationDocumentsDirectory();

      if (directory == null) {
        throw Exception('Could not access storage');
      }

      final savePath = '${directory.path}/${plan['fileName']}';
      final file = File(savePath);

      // Check if file already exists
      if (await file.exists()) {
        final shouldOverwrite = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('File Exists'),
            content: const Text('This file already exists. Do you want to overwrite it?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Overwrite'),
              ),
            ],
          ),
        );

        if (shouldOverwrite != true) {
          return;
        }
      }

      setState(() {
        _isDownloading = true;
        _downloadProgress = 0;
      });

      // Show download dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Downloading'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(value: _downloadProgress / 100),
                  const SizedBox(height: 16),
                  Text('${_downloadProgress.toStringAsFixed(0)}% complete'),
                ],
              ),
            );
          },
        ),
      );

      // Download the file
      final dio = Dio();
      await dio.download(
        plan['fileUrl'],
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _downloadProgress = (received / total * 100);
            });
          }
        },
      );

      // Close dialog
      Navigator.pop(context);

      setState(() {
        _isDownloading = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download complete: ${plan['fileName']}'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'Open',
            textColor: Colors.white,
            onPressed: () => _openDownloadedFile(savePath),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Close dialog if still open
      setState(() {
        _isDownloading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool> _requestStoragePermissions() async {
    if (Platform.isAndroid) {
      if (await Permission.storage.request().isGranted) {
        return true;
      }

      // For Android 13+
      if (await Permission.manageExternalStorage.request().isGranted) {
        return true;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage permission is required to download files')),
      );
      return false;
    } else if (Platform.isIOS) {
      if (await Permission.photos.request().isGranted) {
        return true;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photos permission is required to save files')),
      );
      return false;
    }
    return true;
  }

  Future<void> _openDownloadedFile(String filePath) async {
    try {
      final result = await OpenFile.open(filePath);
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open file: ${result.message}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening file: $e')),
      );
    }
  }

  Icon _getFileTypeIcon(String fileType) {
    if (fileType.contains('pdf')) {
      return const Icon(Iconsax.document, size: 16, color: Colors.red);
    } else if (fileType.contains('jpg') ||
        fileType.contains('jpeg') ||
        fileType.contains('png')) {
      return const Icon(Iconsax.gallery, size: 16, color: PBMCTheme.accentColor);
    } else if (fileType.contains('doc') || fileType.contains('docx')) {
      return const Icon(Iconsax.document_text, size: 16, color: PBMCTheme.accentColor);
    }
    return const Icon(Iconsax.document_download, size: 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: Text(
          "${widget.doctorData['name']}'s Plans",
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
        body: PBMCTheme.buildBackground(
          child:_isLoading
          ? const Center(child: CircularProgressIndicator(color: PBMCTheme.primaryColor))
          : Column(
        children: [
          // Plans List
          Expanded(
            child: _plans.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.note_remove, size: 60, color: PBMCTheme.secondaryColor),
                  const SizedBox(height: 16),
                  Text(
                    'No plans available yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: PBMCTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Check back later or request a custom plan',
                    style: TextStyle(
                      color: PBMCTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _plans.length,
              itemBuilder: (context, index) {
                final plan = _plans[index];
                final date = plan['createdAt'] != null
                    ? DateFormat.yMMMd().format(plan['createdAt'].toDate())
                    : 'Unknown';
                final fileSize = (plan['fileSize'] / 1024).toStringAsFixed(2);
                return Card(
                  color: PBMCTheme.primaryColor,
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _viewPlan(plan),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  plan['planTitle'],
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: PBMCTheme.accentColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '\PKR ${plan['price']}',
                                  style: TextStyle(
                                    color: PBMCTheme.cardColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _getFileTypeIcon(plan['fileType']),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${plan['fileName']} • ${plan['fileType'].toUpperCase()} • ${fileSize}KB',
                                  style: TextStyle(
                                    color: PBMCTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Iconsax.calendar,
                                size: 16,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Uploaded: $date',
                                style: TextStyle(
                                  color: PBMCTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _viewPlan(plan),
                                icon: const Icon(
                                  Iconsax.eye, size: 18,
                                  color: PBMCTheme.accentColor,
                                ),
                                label: const Text('View',
                                  style: TextStyle(
                                    color: PBMCTheme.accentColor,
                                  ),),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  side: BorderSide(
                                      color: PBMCTheme.accentColor),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () => _purchasePlan(plan['planId']),
                                icon: const Icon(Iconsax.shopping_cart, size: 18),
                                label: const Text('Purchase'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: PBMCTheme.accentColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Custom Plan Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomPlanRequestScreen(nutritionistId: widget.doctorData['uid'], ),
                  ),
                );
              },
              icon: const Icon(Iconsax.add),
              label: const Text('Request Custom Plan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    )
    );
  }
}