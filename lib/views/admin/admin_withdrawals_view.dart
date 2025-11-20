import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminWithdrawalsView extends StatefulWidget {
  @override
  _AdminWithdrawalsViewState createState() => _AdminWithdrawalsViewState();
}

class _AdminWithdrawalsViewState extends State<AdminWithdrawalsView> {
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('withdrawals')
        .orderBy('RequestDate', descending: true)
        .get();

    List<Map<String, dynamic>> tempList = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(data['UserID_SP']).get();
      final userData = userDoc.data();

      tempList.add({
        'RequestID': data['RequestID'],
        'UserID_SP': data['UserID_SP'],
        'Amount': data['Amount'],
        'RequestDate': (data['RequestDate'] as Timestamp).toDate(),
        'Status': data['Status'],
        'UName': userData?['UName'] ?? 'Unknown',
      });
    }

    setState(() {
      requests = tempList;
      isLoading = false;
    });
  }

  Future<void> _approveRequest(String requestID) async {
    await FirebaseFirestore.instance.collection('withdrawals').doc(requestID).update({
      'Status': 'Approved',
      'ApprovedDate': DateTime.now(),
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request approved')));
    _loadRequests(); // Refresh list
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'en_MY', symbol: 'RM');

    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        title: Text('Withdrawal Requests', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Color(0xFFfcfaf5)),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : requests.isEmpty
          ? Center(child: Text("No withdrawal requests."))
          : ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: requests.length,
        itemBuilder: (context, index) {
          final r = requests[index];
          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            margin: EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Request ID: ${r['RequestID']}", style: TextStyle(fontWeight: FontWeight.bold)),
                  Text("Service Provider: ${r['UName']}"),
                  Text("Amount: ${currencyFormat.format(r['Amount'])}"),
                  Text("Date: ${DateFormat.yMMMd().format(r['RequestDate'])}"),
                  Text("Status: ${r['Status']}"),
                  if (r['Status'] == 'Pending')
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: () => _approveRequest(r['RequestID']),
                        icon: Icon(Icons.check),
                        label: Text("Approve"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF1b3a54),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
