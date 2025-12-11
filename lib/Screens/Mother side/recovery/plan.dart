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
import 'PaymentConfirmationScreen.dart';
import 'package:pbmc/services/stripe_payment_service.dart';

class NutritionistPlansScreen extends StatefulWidget {
  final Map<String, dynamic> doctorData;

  const NutritionistPlansScreen({super.key, required this.doctorData});

  @override
  State<NutritionistPlansScreen> createState() =>
      _NutritionistPlansScreenState();
}

class _NutritionistPlansScreenState extends State<NutritionistPlansScreen> {
  List<Map<String, dynamic>> _plans = [];
  Map<String, bool> _purchaseStatus = {}; // Track which plans are purchased
  bool _isLoading = true;
  bool _isDownloading = false;
  bool _isEditing = false;
  double _downloadProgress = 0;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _checkPurchaseStatus(String planId) async {
    final isPurchased = await StripePaymentService.isPlanPurchased(planId);
    if (mounted) {
      setState(() {
        _purchaseStatus[planId] = isPurchased;
      });
    }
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
          'description': d['description'] ?? '',
          'fileName': d['fileName'] ?? '',
          'fileUrl': d['fileUrl'] ?? '',
          'fileType': d['fileType']?.toLowerCase() ?? '',
          'fileSize': d['fileSize'] ?? 0,
          'price': d['price'] ?? 0,
          'doctorName': d['doctorName'] ?? '',
          'doctorId': widget.doctorData['uid'],
          'createdAt': d['createdAt'],
        };
      }).toList();

      setState(() {
        _plans = data;
        _isLoading = false;
      });

      // Check purchase status for each plan
      for (final plan in data) {
        _checkPurchaseStatus(plan['planId']);
      }
    } catch (e) {
      print("❌ Error loading plans: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _navigateToPayment(Map<String, dynamic> plan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentConfirmationScreen(
          planData: plan,
          nutritionistName: widget.doctorData['name'] ?? 'Unknown',
        ),
      ),
    );
    // Refresh purchase status after returning from payment
    _checkPurchaseStatus(plan['planId']);
  }

  void _showFullDescription(String title, String description) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: PBMCTheme.cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: PBMCTheme.textSecondary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: PBMCTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Iconsax.document_text,
                      color: PBMCTheme.primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Plan Description',
                          style: TextStyle(
                            fontSize: 14,
                            color: PBMCTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: PBMCTheme.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(color: PBMCTheme.textSecondary.withOpacity(0.1)),
            // Description content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Text(
                  description,
                  style: TextStyle(
                    fontSize: 15,
                    color: PBMCTheme.textPrimary,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _viewPlan(Map<String, dynamic> plan) async {
    // Check if plan is purchased
    final isPurchased = _purchaseStatus[plan['planId']] ?? false;
    if (!isPurchased) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Iconsax.lock, color: Colors.white),
              SizedBox(width: 8),
              Expanded(child: Text('Please purchase this plan to view it')),
            ],
          ),
          backgroundColor: PBMCTheme.errorColor,
          action: SnackBarAction(
            label: 'Pay Now',
            textColor: Colors.white,
            onPressed: () => _navigateToPayment(plan),
          ),
        ),
      );
      return;
    }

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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error viewing file: $e')));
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
            content: const Text(
              'This file already exists. Do you want to overwrite it?',
            ),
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
        const SnackBar(
          content: Text('Storage permission is required to download files'),
        ),
      );
      return false;
    } else if (Platform.isIOS) {
      if (await Permission.photos.request().isGranted) {
        return true;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photos permission is required to save files'),
        ),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening file: $e')));
    }
  }

  Widget _buildActionButtons(Map<String, dynamic> plan) {
    final planId = plan['planId'];
    final isPurchased = _purchaseStatus[planId] ?? false;

    if (isPurchased) {
      // Plan is purchased - show view button and purchased badge
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: PBMCTheme.successColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: PBMCTheme.successColor, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.check_circle,
                  size: 16,
                  color: PBMCTheme.successColor,
                ),
                SizedBox(width: 6),
                Text(
                  'Purchased',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _viewPlan(plan),
              icon: const Icon(
                Iconsax.eye,
                size: 20,
                color: PBMCTheme.primaryColor,
              ),
              label: const Text(
                'View Plan',
                style: TextStyle(
                  color: PBMCTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
            ),
          ),
        ],
      );
    } else {
      // Plan not purchased - show locked view and pay now button
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton.icon(
            onPressed: null, // Disabled until purchased
            icon: const Icon(Iconsax.lock, size: 18, color: Colors.white54),
            label: const Text(
              'Locked',
              style: TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: const BorderSide(color: Colors.white38, width: 1.5),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: () => _navigateToPayment(plan),
            icon: const Icon(
              Iconsax.card,
              size: 18,
              color: PBMCTheme.primaryColor,
            ),
            label: const Text(
              'Pay Now',
              style: TextStyle(
                color: PBMCTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
          ),
        ],
      );
    }
  }

  Icon _getFileTypeIcon(String fileType) {
    if (fileType.contains('pdf')) {
      return const Icon(Iconsax.document, size: 16, color: Colors.red);
    } else if (fileType.contains('jpg') ||
        fileType.contains('jpeg') ||
        fileType.contains('png')) {
      return const Icon(
        Iconsax.gallery,
        size: 16,
        color: PBMCTheme.accentColor,
      );
    } else if (fileType.contains('doc') || fileType.contains('docx')) {
      return const Icon(
        Iconsax.document_text,
        size: 16,
        color: PBMCTheme.accentColor,
      );
    }
    return const Icon(Iconsax.document_download, size: 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        title: Text(
          "${widget.doctorData['name']}'s Plans",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: PBMCTheme.cardColor,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: PBMCTheme.primaryColor),
              )
            : Column(
                children: [
                  // Plans List
                  Expanded(
                    child: _plans.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Iconsax.note_remove,
                                  size: 60,
                                  color: PBMCTheme.secondaryColor,
                                ),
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
                                  ? DateFormat.yMMMd().format(
                                      plan['createdAt'].toDate(),
                                    )
                                  : 'Unknown';
                              final fileSize = (plan['fileSize'] / 1024)
                                  .toStringAsFixed(2);
                              return Card(
                                elevation: 6,
                                margin: const EdgeInsets.only(bottom: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        PBMCTheme.secondaryColor.withOpacity(
                                          0.9,
                                        ),
                                        PBMCTheme.primaryColor.withOpacity(0.9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: PBMCTheme.primaryColor
                                            .withOpacity(0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      final isPurchased =
                                          _purchaseStatus[plan['planId']] ??
                                          false;
                                      if (isPurchased) {
                                        _viewPlan(plan);
                                      } else {
                                        _navigateToPayment(plan);
                                      }
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  plan['planTitle'],
                                                  style: const TextStyle(
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                    letterSpacing: 0.5,
                                                  ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(25),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withOpacity(0.2),
                                                      blurRadius: 8,
                                                      offset: const Offset(
                                                        0,
                                                        2,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: Text(
                                                  'PKR ${plan['price']}',
                                                  style: const TextStyle(
                                                    color:
                                                        PBMCTheme.primaryColor,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (plan['description'] != null &&
                                              plan['description']
                                                  .toString()
                                                  .trim()
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 12),
                                            InkWell(
                                              onTap: () => _showFullDescription(
                                                plan['planTitle'],
                                                plan['description'],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  12,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.3),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Icon(
                                                      Iconsax.document_text,
                                                      size: 16,
                                                      color: Colors.white
                                                          .withOpacity(0.9),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        plan['description'],
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withOpacity(
                                                                0.95,
                                                              ),
                                                          fontSize: 13,
                                                          height: 1.4,
                                                        ),
                                                        maxLines: 3,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Icon(
                                                      Icons.arrow_forward_ios,
                                                      size: 14,
                                                      color: Colors.white
                                                          .withOpacity(0.7),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              _getFileTypeIcon(
                                                plan['fileType'],
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${plan['fileName']} • ${plan['fileType'].toUpperCase()} • ${fileSize}KB',
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withOpacity(0.9),
                                                    fontSize: 13,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                                                  color: Colors.white
                                                      .withOpacity(0.85),
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          _buildActionButtons(plan),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Custom Plan Button
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: PBMCTheme.cardColor,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: PBMCTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: PBMCTheme.primaryColor.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomPlanRequestScreen(
                                nutritionistId: widget.doctorData['uid'],
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Iconsax.add, color: Colors.white),
                        label: const Text(
                          'Request Custom Plan',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          minimumSize: const Size(double.infinity, 56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
