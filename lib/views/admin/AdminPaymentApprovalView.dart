import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminPaymentApprovalView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text("Payment Approvals", style: TextStyle(color: Color(0xFFfcfaf5))),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Color(0xFFfcfaf5)),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('payments')
            .where('PaymentStatus', isEqualTo: 'AwaitingVerification')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

          final payments = snapshot.data!.docs;

          if (payments.isEmpty) return Center(child: Text("No payments awaiting verification."));

          return ListView.builder(
            itemCount: payments.length,
              itemBuilder: (context, index) {
                final paymentDoc = payments[index];
                final data = paymentDoc.data() as Map<String, dynamic>;
                final docID = paymentDoc.id;

                return FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('PaymentID', isEqualTo: data['PaymentID'])
                      .limit(1)
                      .get(),
                  builder: (context, bookingSnap) {
                    if (!bookingSnap.hasData) return ListTile(title: Text("Loading..."));

                    if (bookingSnap.data!.docs.isEmpty) return ListTile(title: Text("⚠️ Booking not found"));

                    final booking = bookingSnap.data!.docs.first;
                    final bookingData = booking.data() as Map<String, dynamic>;

                    final userFuture = FirebaseFirestore.instance
                        .collection('users')
                        .doc(bookingData['UserID_Cust'])
                        .get();

                    final serviceFuture = FirebaseFirestore.instance
                        .collection('services')
                        .doc(bookingData['ServiceID'])
                        .get();

// Start with these two
                    final futures = <Future<DocumentSnapshot>>[
                      userFuture,
                      serviceFuture,
                    ];

// Conditionally add package fetch
                    if (bookingData['PackageID'] != null) {
                      futures.add(
                        FirebaseFirestore.instance
                            .collection('services')
                            .doc(bookingData['ServiceID'])
                            .collection('packages')
                            .doc(bookingData['PackageID'])
                            .get(),
                      );
                    }

                    return FutureBuilder<List<DocumentSnapshot>>(
                      future: Future.wait(futures),

                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return ListTile(title: Text("Loading details..."));

                        final user = snapshot.data![0].data() as Map<String, dynamic>?;
                        final service = snapshot.data![1].data() as Map<String, dynamic>?;

                        final package = snapshot.data!.length > 2
                            ? snapshot.data![2].data() as Map<String, dynamic>?
                            : null;


                        return Card(
                          margin: EdgeInsets.all(10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Left: Main payment info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Payment ID: ${data['PaymentID']}", style: TextStyle(fontWeight: FontWeight.bold)),
                                      SizedBox(height: 4),
                                      Text("👤 Customer: ${user?['UName']} | ${user?['UEmail']}"),
                                      Text("🛠️ Service: ${service?['ServiceName']}"),
                                      Text("📦 Package: ${package?['PackageName'] ?? 'N/A'}"),
                                      Text("🕒 Date: ${bookingData['Date']} | ${bookingData['StartTime']} - ${bookingData['EndTime']}"),
                                      Text("💰 Amount: RM ${data['Amount'] ?? '-'}"),
                                      Text("Method: ${data['PayMethod'] ?? '-'}"),
                                      Text("Submitted: ${data['PaymentDate']?.toDate().toString().substring(0, 19) ?? '-'}"),
                                      if (data['ReceiptURL'] != null)
                                        TextButton(
                                          onPressed: () => launchUrl(Uri.parse(data['ReceiptURL'])),
                                          child: Text("📄 View Receipt PDF"),
                                        ),
                                    ],
                                  ),
                                ),

                                // Right: Action buttons
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.check_circle, color: Colors.green),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance.collection('payments').doc(docID).update({
                                          'PaymentStatus': 'Confirmed',
                                        });
                                        final bookingID = booking.id;
                                        await FirebaseFirestore.instance.collection('bookings').doc(bookingID).update({
                                          'BookingStatus': 'Confirmed',
                                        });
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.cancel, color: Colors.red),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance.collection('payments').doc(docID).update({
                                          'PaymentStatus': 'Rejected',
                                        });
                                        final bookingID = booking.id;
                                        await FirebaseFirestore.instance.collection('bookings').doc(bookingID).update({
                                          'BookingStatus': 'Rejected',
                                        });
                                      },
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        );

                      },
                    );
                  },
                );
              }

          );
        },
      ),
    );
  }
}
