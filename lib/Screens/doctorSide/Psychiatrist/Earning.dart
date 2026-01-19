import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';

class EarningScreen extends StatelessWidget {
  const EarningScreen({super.key});

  static const _appointmentsColl = 'appointments';
  static const _historyColl      = 'session_history';
  static const _paymentsSub1     = 'payments'; // preferred subcollection name
  static const _paymentsSub2     = 'payment';  // fallback
  static const _paymentsTop1     = 'payments'; // possible top-level collection
  static const _paymentsTop2     = 'payment';  // fallback top-level

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Please sign in as doctor.')));
    }

    final apptStream = FirebaseFirestore.instance
        .collection(_appointmentsColl)
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['scheduled', 'paid', 'completed'])
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.motherDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: StreamBuilder<QuerySnapshot>(
          stream: apptStream,
          builder: (context, apptSnap) {
            if (apptSnap.hasError) {
              return _ErrorView(
                message: 'Could not load appointments.\n${apptSnap.error}',
                hint: 'Check rules and indexes.',
              );
            }
            if (apptSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final liveAppts = apptSnap.data?.docs ?? const [];
            return FutureBuilder<_PaymentBundle>(
              future: _loadAllPaymentsAndMeta(uid, liveAppts),
              builder: (context, paySnap) {
                if (paySnap.hasError) {
                  return _ErrorView(
                    message: 'Could not load payments.\n${paySnap.error}',
                    hint: 'We query collectionGroup + top-level + subcollections.',
                  );
                }
                if (!paySnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final bundle = paySnap.data!;
                final grand  = bundle.grandTotal;

                final apptIds = bundle.metaByApptId.keys.toList()
                  ..sort((a, b) {
                    final ta = bundle.bestSortTs(bundle.metaByApptId[a]!);
                    final tb = bundle.bestSortTs(bundle.metaByApptId[b]!);
                    return tb.compareTo(ta);
                  });

                if (apptIds.isEmpty) {
                  return const Center(
                    child: Text('No earnings yet.', style: TextStyle(color: Colors.white)),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Earnings',
                          style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16)),
                      const SizedBox(height: 8),
                      Text('Rs ${grand.toStringAsFixed(0)}',
                          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.separated(
                          itemCount: apptIds.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final apptId = apptIds[i];
                            final meta   = bundle.metaByApptId[apptId]!;
                            final total  = bundle.perApptTotals[apptId] ?? 0.0;
                            final pays   = bundle.perApptPayments[apptId] ?? const <PaymentRecord>[];

                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: PBMCTheme.motherPrimary.withOpacity(0.2)),
                              ),
                              child: ExpansionTile(
                                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                                collapsedIconColor: Colors.white70,
                                iconColor: Colors.white70,
                                title: Text(meta.patient, style: const TextStyle(color: Colors.white)),
                                subtitle: Text(
                                  [meta.slotLabel, meta.status].where((s) => s.isNotEmpty).join(' • '),
                                  style: const TextStyle(color: Colors.white70),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Text('Rs ${total.toStringAsFixed(0)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                children: [
                                  if (pays.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text('No successful payments', style: TextStyle(color: Colors.white70)),
                                      ),
                                    )
                                  else
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Column(
                                        children: pays.map((p) {
                                          final dt = p.createdAt?.toDate();
                                          final when = dt != null ? dt.toLocal().toString() : '';
                                          return ListTile(
                                            dense: true,
                                            title: Text('Rs ${p.amount.toStringAsFixed(0)} • ${p.provider.toUpperCase()}',
                                                style: const TextStyle(color: Colors.white)),
                                            subtitle: Text(
                                              [
                                                if (p.currency.isNotEmpty) p.currency,
                                                if (p.status.isNotEmpty) p.status,
                                                if (when.isNotEmpty) when,
                                              ].join(' • '),
                                              style: const TextStyle(color: Colors.white70),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Pull this doctor's appointment IDs from BOTH collections, then load payments for those IDs only.
  Future<_PaymentBundle> _loadAllPaymentsAndMeta(
      String doctorUid, List<QueryDocumentSnapshot> liveAppts) async {

    final metaByApptId = <String, _ApptMeta>{};
    final tokenToAppt  = <String, String>{}; // map any token -> canonical apptId

    String _s(Object? v) => (v ?? '').toString().trim();

    void _indexTokensForAppt(String canonicalApptId, Map<String, dynamic> m, {String? docId}) {
      final tokens = <String>{
        _s(docId),
        _s(m['id']),
        _s(m['appointmentId']),
        _s(m['requestId']),
      }..removeWhere((e) => e.isEmpty);
      for (final t in tokens) tokenToAppt[t] = canonicalApptId;
    }

    // 1) Live appointments
    for (final d in liveAppts) {
      final m = d.data() as Map<String, dynamic>? ?? {};
      final apptId  = _s(m['id']).isNotEmpty ? _s(m['id']) : d.id;
      final patient = _s(m['motherName']).isNotEmpty ? _s(m['motherName']) : 'Mother';
      final slot    = _s(m['slotLabel']);
      final status  = _s(m['status']);
      final updated = m['updatedAt'] is Timestamp ? m['updatedAt'] as Timestamp : null;
      final created = m['createdAt'] is Timestamp ? m['createdAt'] as Timestamp : null;

      metaByApptId[apptId] = _ApptMeta(
        apptId: apptId,
        patient: patient,
        slotLabel: slot,
        status: status,
        fromHistory: false,
        migratedAt: null,
        endedAt: null,
        updatedAt: updated,
        createdAt: created,
        apptRef: d.reference,
      );
      _indexTokensForAppt(apptId, m, docId: d.id);
    }

    // 2) History (no orderBy → no index needed)
    final hist = await FirebaseFirestore.instance
        .collection(_historyColl)
        .where('doctorId', isEqualTo: doctorUid)
        .get();

    for (final d in hist.docs) {
      final m = d.data() as Map<String, dynamic>? ?? {};
      final srcId  = _s(m['sourceAppointmentId']);
      if (srcId.isEmpty) continue;

      metaByApptId.putIfAbsent(srcId, () {
        final patient = _s(m['motherName']).isNotEmpty ? _s(m['motherName']) : 'Mother';
        final slot    = _s(m['slotLabel']);
        final status  = _s(m['finalStatus']).isNotEmpty ? _s(m['finalStatus']) : _s(m['status']);
        final migrated= m['migratedAt'] is Timestamp ? m['migratedAt'] as Timestamp : null;
        final ended   = m['endedAt']    is Timestamp ? m['endedAt']    as Timestamp : null;
        final updated = m['updatedAt']  is Timestamp ? m['updatedAt']  as Timestamp : null;
        final created = m['createdAt']  is Timestamp ? m['createdAt']  as Timestamp : null;
        return _ApptMeta(
          apptId: srcId,
          patient: patient,
          slotLabel: slot,
          status: status,
          fromHistory: true,
          migratedAt: migrated,
          endedAt: ended,
          updatedAt: updated,
          createdAt: created,
          apptRef: null,
        );
      });

      // tokens from history too
      _indexTokensForAppt(srcId, m, docId: srcId);
    }

    if (metaByApptId.isEmpty) return _PaymentBundle.empty();

    // Build token sets for queries
    final tokens = tokenToAppt.keys.toList();
    final chunks = _chunk(tokens, 10); // whereIn limit

    final perApptPaymentRecords = <String, List<PaymentRecord>>{};

    Future<void> _ingestPayment(Map<String, dynamic> data) async {
      final apptTokenA = _s(data['appointmentId']);
      final apptTokenB = _s(data['requestId']);
      String? canonical;
      if (tokenToAppt.containsKey(apptTokenA)) canonical = tokenToAppt[apptTokenA];
      else if (tokenToAppt.containsKey(apptTokenB)) canonical = tokenToAppt[apptTokenB];
      if (canonical == null) return; // not this doctor's appointment
      if (_s(data['status']).toLowerCase() != 'succeeded') return;

      (perApptPaymentRecords[canonical] ??= []).add(PaymentRecord.fromMap(data));
    }

    // 3a) collectionGroup('payments') by appointmentId
    try {
      for (final c in chunks) {
        final q1 = await FirebaseFirestore.instance
            .collectionGroup(_paymentsSub1)
            .where('appointmentId', whereIn: c)
            .get();
        for (final d in q1.docs) { await _ingestPayment(d.data()); }

        final q2 = await FirebaseFirestore.instance
            .collectionGroup(_paymentsSub1)
            .where('requestId', whereIn: c)
            .get();
        for (final d in q2.docs) { await _ingestPayment(d.data()); }
      }
    } on FirebaseException {
      // ignore here; we'll still do top-level + per-appt fallbacks below
    }

    // 3b) top-level 'payments' / 'payment'
    for (final top in <String>[_paymentsTop1, _paymentsTop2]) {
      try {
        for (final c in chunks) {
          final q1 = await FirebaseFirestore.instance
              .collection(top)
              .where('appointmentId', whereIn: c)
              .get();
          for (final d in q1.docs) { await _ingestPayment(d.data()); }

          final q2 = await FirebaseFirestore.instance
              .collection(top)
              .where('requestId', whereIn: c)
              .get();
          for (final d in q2.docs) { await _ingestPayment(d.data()); }
        }
      } on FirebaseException {
        // skip silently; not all projects have top-level collections
      }
    }

    // 3c) per-appointment subcollections (only for live appts we still have a ref for)
    for (final meta in metaByApptId.values) {
      if (meta.apptRef == null) continue;
      try {
        final qs = await meta.apptRef!
            .collection(_paymentsSub1)
            .where('status', isEqualTo: 'succeeded')
            .get();
        for (final d in qs.docs) { await _ingestPayment({...d.data(), 'appointmentId': meta.apptId}); }
      } on FirebaseException {
        final qs2 = await meta.apptRef!
            .collection(_paymentsSub2)
            .where('status', isEqualTo: 'succeeded')
            .get();
        for (final d in qs2.docs) { await _ingestPayment({...d.data(), 'appointmentId': meta.apptId}); }
      }
    }

    // 4) Aggregate
    final perApptTotals = <String, double>{};
    double grand = 0;
    perApptPaymentRecords.forEach((apptId, list) {
      final sum = list.fold<double>(0.0, (a, b) => a + b.amount);
      perApptTotals[apptId] = sum;
      grand += sum;
    });

    return _PaymentBundle(
      perApptPayments: perApptPaymentRecords,
      perApptTotals: perApptTotals,
      grandTotal: grand,
      metaByApptId: metaByApptId,
    );
  }

  List<List<T>> _chunk<T>(List<T> items, int size) {
    final out = <List<T>>[];
    for (var i = 0; i < items.length; i += size) {
      out.add(items.sublist(i, i + size > items.length ? items.length : i + size));
    }
    return out;
  }
}

class PaymentRecord {
  final double amount;
  final String currency;
  final String status;
  final String provider;
  final String id;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  PaymentRecord({
    required this.amount,
    required this.currency,
    required this.status,
    required this.provider,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentRecord.fromMap(Map<String, dynamic> m) {
    final amt = (m['amount'] ?? 0);
    return PaymentRecord(
      amount: (amt is num) ? amt.toDouble() : double.tryParse(amt.toString()) ?? 0,
      currency: (m['currency'] ?? '').toString(),
      status: (m['status'] ?? '').toString(),
      provider: (m['provider'] ?? '').toString(),
      id: (m['id'] ?? '').toString(),
      createdAt: m['createdAt'] is Timestamp ? m['createdAt'] as Timestamp : null,
      updatedAt: m['updatedAt'] is Timestamp ? m['updatedAt'] as Timestamp : null,
    );
  }
}

class _ApptMeta {
  final String apptId;
  final String patient;
  final String slotLabel;
  final String status;
  final bool fromHistory;
  final Timestamp? migratedAt;
  final Timestamp? endedAt;
  final Timestamp? updatedAt;
  final Timestamp? createdAt;
  final DocumentReference? apptRef;

  _ApptMeta({
    required this.apptId,
    required this.patient,
    required this.slotLabel,
    required this.status,
    required this.fromHistory,
    required this.migratedAt,
    required this.endedAt,
    required this.updatedAt,
    required this.createdAt,
    required this.apptRef,
  });
}

class _PaymentBundle {
  final Map<String, List<PaymentRecord>> perApptPayments;
  final Map<String, double> perApptTotals;
  final double grandTotal;
  final Map<String, _ApptMeta> metaByApptId;

  _PaymentBundle({
    required this.perApptPayments,
    required this.perApptTotals,
    required this.grandTotal,
    required this.metaByApptId,
  });

  static _PaymentBundle empty() => _PaymentBundle(
    perApptPayments: const {},
    perApptTotals: const {},
    grandTotal: 0,
    metaByApptId: const {},
  );

  DateTime bestSortTs(_ApptMeta m) =>
      (m.migratedAt ?? m.endedAt ?? m.updatedAt ?? m.createdAt)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
}

class _ErrorView extends StatelessWidget {
  final String message;
  final String? hint;
  const _ErrorView({required this.message, this.hint});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.white70, size: 40),
            const SizedBox(height: 12),
            Text(message,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                textAlign: TextAlign.center),
            if (hint != null) ...[
              const SizedBox(height: 8),
              Text(hint!,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
