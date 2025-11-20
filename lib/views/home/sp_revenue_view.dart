import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class SPRevenueView extends StatefulWidget {
  @override
  _SPRevenueViewState createState() => _SPRevenueViewState();
}

class _SPRevenueViewState extends State<SPRevenueView> {
  double totalEarnings = 0.0;
  double withdrawn = 0.0;
  double platformFee = 0.0;
  double withdrawable = 0.0;
  bool isLoading = true;

  bool get _canWithdraw => withdrawable > 0.0;

  @override
  void initState() {
    super.initState();
    _calculateRevenue();
  }

  Future<void> _calculateRevenue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;

    // 1) Completed bookings for this SP
    final bookingsSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('UserID_SP', isEqualTo: uid)
        .where('BookingStatus', isEqualTo: 'Completed')
        .get();

    final paymentIDs = <String>[
      for (final doc in bookingsSnapshot.docs)
        if (doc.data()['PaymentID'] != null) doc.data()['PaymentID'] as String
    ];

    // 2) Confirmed payments
    double earnings = 0.0;
    if (paymentIDs.isNotEmpty) {
      final paymentsSnapshot = await FirebaseFirestore.instance
          .collection('payments')
          .where(FieldPath.documentId, whereIn: paymentIDs)
          .where('PaymentStatus', isEqualTo: 'Confirmed')
          .get();

      for (final doc in paymentsSnapshot.docs) {
        final amt = doc.data()['Amount'] ?? 0.0;
        earnings += (amt is int) ? amt.toDouble() : (amt as double);
      }
    }

    // 3) Approved withdrawals
    final withdrawalSnapshot = await FirebaseFirestore.instance
        .collection('withdrawals')
        .where('UserID_SP', isEqualTo: uid)
        .where('Status', isEqualTo: 'Approved')
        .get();

    double withdrawnAmount = 0.0;
    for (final doc in withdrawalSnapshot.docs) {
      final amt = doc.data()['Amount'] ?? 0.0;
      withdrawnAmount += (amt is int) ? amt.toDouble() : (amt as double);
    }

    final fee = earnings * 0.05;
    final balance = (earnings - fee - withdrawnAmount).clamp(0.0, double.infinity);

    setState(() {
      totalEarnings = earnings;
      withdrawn = withdrawnAmount;
      platformFee = fee;
      withdrawable = balance;
      isLoading = false;
    });
  }

  Future<void> _requestWithdrawal() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (!_canWithdraw) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Exceeds available balance")),
      );
      return;
    }

    final uid = user.uid;
    final now = DateTime.now();
    final requestID = 'WR${now.millisecondsSinceEpoch}';

    await FirebaseFirestore.instance.collection('withdrawals').doc(requestID).set({
      'RequestID': requestID,
      'UserID_SP': uid,
      'Amount': withdrawable,
      'RequestDate': now,
      'Status': 'Pending',
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Withdrawal request sent")),
    );
    _calculateRevenue();
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'en_MY', symbol: 'RM');

    final buttonStyle = ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      textStyle: const TextStyle(fontSize: 16),
      // Color depends on availability
      backgroundColor: _canWithdraw ? const Color(0xFF1b3a54) : Colors.grey.shade400,
      elevation: _canWithdraw ? 2 : 0,
    ).copyWith(
      overlayColor: MaterialStateProperty.resolveWith(
            (states) => _canWithdraw ? null : Colors.transparent,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFfcfaf5),
      appBar: AppBar(
        title: const Text("Revenue Management"),
        backgroundColor: const Color(0xFF1b3a54),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Total Earnings:", style: TextStyle(fontSize: 16)),
            Text(currencyFormat.format(totalEarnings),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            const Text("Platform Fee (5%):", style: TextStyle(fontSize: 16)),
            Text(currencyFormat.format(platformFee),
                style: const TextStyle(fontSize: 20, color: Colors.red)),
            const SizedBox(height: 16),

            const Text("Withdrawn:", style: TextStyle(fontSize: 16)),
            Text(currencyFormat.format(withdrawn),
                style: TextStyle(fontSize: 20, color: Colors.black54)),
            const SizedBox(height: 16),

            const Text("Withdrawable Balance:", style: TextStyle(fontSize: 16)),
            Text(currencyFormat.format(withdrawable),
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 32),

            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.attach_money),
                label: const Text("Request Withdrawal"),
                // Always handle tap; show SnackBar if not enough
                onPressed: _requestWithdrawal,
                style: buttonStyle,
              ),
            ),

            if (!_canWithdraw)
              const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Center(
                  child: Text(
                    "Exceeds available balance",
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

