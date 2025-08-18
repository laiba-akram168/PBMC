// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:pbmc/constants/pbmc_theme.dart';
// import 'PaymentSelection.dart';
//
// class RequestStatusScreen extends StatelessWidget {
//   final String requestId;
//   const RequestStatusScreen({super.key, required this.requestId});
//
//   @override
//   Widget build(BuildContext context) {
//     final ref = FirebaseFirestore.instance.collection('therapy_requests').doc(requestId);
//     return Scaffold(
//       appBar: AppBar(title: const Text('Request Status'), backgroundColor: PBMCTheme.cardColor),
//       body: PBMCTheme.buildBackground(
//         child: StreamBuilder<DocumentSnapshot>(
//           stream: ref.snapshots(),
//           builder: (context, snap) {
//             if (!snap.hasData) return const Center(child: CircularProgressIndicator());
//             if (!snap.data!.exists) return const Center(child: Text('Request not found.'));
//             final m = (snap.data!.data() ?? {}) as Map<String, dynamic>;
//             final status     = (m['status'] ?? 'pending').toString();
//             final doctorId   = (m['doctorId'] ?? '').toString();
//             final doctorName = (m['doctorName'] ?? '').toString();
//             final fee        = ((m['fee'] ?? 0) as num).toDouble();
//             final slotLabel  = (m['slotLabel'] ?? '').toString();
//             final method     = (m['method'] ?? 'video').toString();
//
//             String msg;
//             switch (status) {
//               case 'pending':  msg = 'Waiting for doctor approval...'; break;
//               case 'approved':
//               case 'accepted': msg = 'Doctor accepted your request.'; break;
//               case 'rejected': msg = 'Doctor rejected this request.'; break;
//               case 'paid':     msg = 'Payment complete. Session confirmed.'; break;
//               default:         msg = 'Status: $status';
//             }
//
//             return Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text('Doctor: $doctorName', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
//                   const SizedBox(height: 6),
//                   Text('Slot: $slotLabel', style: const TextStyle(color: Colors.white70)),
//                   Text('Method: $method', style: const TextStyle(color: Colors.white70)),
//                   const Divider(height: 24, color: Colors.white24),
//                   Text(msg, style: const TextStyle(color: Colors.white, fontSize: 16)),
//                   const Spacer(),
//                   if (status == 'approved' || status == 'accepted')
//                     SizedBox(
//                       width: double.infinity,
//                       child: ElevatedButton.icon(
//                         icon: const Icon(Icons.payment),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: PBMCTheme.primaryColor,
//                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//                           padding: const EdgeInsets.symmetric(vertical: 14),
//                         ),
//                         onPressed: () {
//                           Navigator.push(context, MaterialPageRoute(
//                             builder: (_) => PaymentSelectionScreen(
//                               requestId: requestId,
//                               doctorId: doctorId,
//                               doctorName: doctorName,
//                               amount: fee,
//                               slotLabel: slotLabel,
//                               method: method,
//                             ),
//                           ));
//                         },
//                         label: const Text('Pay Now'),
//                       ),
//                     ),
//                 ],
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'PaymentSelection.dart';

class RequestStatusScreen extends StatelessWidget {
  final String requestId;
  const RequestStatusScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('therapy_requests').doc(requestId);
    return Scaffold(
      appBar: AppBar(title: const Text('Request Status'), backgroundColor: PBMCTheme.cardColor),
      body: PBMCTheme.buildBackground(
        child: StreamBuilder<DocumentSnapshot>(
          stream: ref.snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (!snap.data!.exists) return const Center(child: Text('Request not found.', style: TextStyle(color: Colors.white)));
            final m = (snap.data!.data() ?? {}) as Map<String, dynamic>;
            final status     = (m['status'] ?? 'pending').toString();
            final doctorId   = (m['doctorId'] ?? '').toString();
            final doctorName = (m['doctorName'] ?? '').toString();
            final fee        = ((m['fee'] ?? 0) as num).toDouble();
            final slotLabel  = (m['slotLabel'] ?? '').toString();
            final method     = (m['method'] ?? 'video').toString();

            String msg;
            switch (status) {
              case 'pending':  msg = 'Waiting for doctor approval...'; break;
              case 'approved':
              case 'accepted': msg = 'Doctor accepted your request.'; break;
              case 'rejected': msg = 'Doctor rejected this request.'; break;
              case 'paid':     msg = 'Payment complete. Session confirmed.'; break;
              default:         msg = 'Status: $status';
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Doctor: $doctorName', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Slot: $slotLabel', style: const TextStyle(color: Colors.white70)),
                Text('Method: $method', style: const TextStyle(color: Colors.white70)),
                const Divider(height: 24, color: Colors.white24),
                Text(msg, style: const TextStyle(color: Colors.white, fontSize: 16)),
                const Spacer(),
                if (status == 'approved' || status == 'accepted')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.payment),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => PaymentSelectionScreen(
                            requestId: requestId,
                            doctorId: doctorId,
                            doctorName: doctorName,
                            amount: fee,
                            slotLabel: slotLabel,
                            method: method,
                          ),
                        ));
                      },
                      label: const Text('Pay Now'),
                    ),
                  ),
              ]),
            );
          },
        ),
      ),
    );
  }
}
