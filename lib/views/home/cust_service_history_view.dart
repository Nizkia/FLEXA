import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../views/home/leave_review_view.dart';

class CustServiceHistoryView extends StatefulWidget {
  @override
  _CustServiceHistoryViewState createState() => _CustServiceHistoryViewState();
}

class _CustServiceHistoryViewState extends State<CustServiceHistoryView> {
  List<Map<String, dynamic>> incomingBookings = [];
  List<Map<String, dynamic>> completedBookings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final bookingsSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('UserID_Cust', isEqualTo: currentUser.uid)
        .get();

    List<Map<String, dynamic>> incoming = [];
    List<Map<String, dynamic>> completed = [];

    for (var doc in bookingsSnapshot.docs) {
      var booking = doc.data();
      booking['BookingID'] = doc.id;

      // Fetch related service name
      final serviceDoc = await FirebaseFirestore.instance
          .collection('services')
          .doc(booking['ServiceID'])
          .get();
      booking['ServiceName'] = serviceDoc.data()?['ServiceName'] ?? 'Unknown';
      booking['BasePrice'] = serviceDoc.data()?['BasePrice'] ?? '0.00';

      // Fetch service provider name and UserID
      final spDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(booking['UserID_SP'])
          .get();
      booking['ProviderName'] = spDoc.data()?['UName'] ?? 'Unknown';
      booking['SP_UserID'] = spDoc.data()?['UserID'] ?? '-';

      if (booking['BookingStatus'] == 'Completed') {
        completed.add(booking);
      } else {
        incoming.add(booking);
      }
    }

    setState(() {
      incomingBookings = incoming;
      completedBookings = completed;
      isLoading = false;
    });
  }

  Widget _buildBookingCard(Map<String, dynamic> b, bool showReviewLink) {
    final date = DateTime.tryParse(b['Date'] ?? '');
    final formattedDate = date != null ? "${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}" : b['Date'];
    final package = b['PackageID'] == null ? 'None' : b['PackageID'];
    final statusColor = b['BookingStatus'] == 'Completed' ? Colors.green : Colors.orange;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xFFfcfaf5),
        border: Border.all(color: Colors.black, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(Icons.book_online, size: 16), SizedBox(width: 6), Flexible(child: Text("${b['ServiceName']} | ${b['BookingID']}", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')))]),
          SizedBox(height: 6),
          Row(children: [Icon(Icons.calendar_today, size: 16), SizedBox(width: 6), Text(formattedDate)]),
          Row(children: [Icon(Icons.card_giftcard, size: 16), SizedBox(width: 6), Text(package)]),
          Row(children: [Icon(Icons.access_time, size: 16), SizedBox(width: 6), Text("${b['StartTime']} - ${b['EndTime']}")]),
          Row(children: [Icon(Icons.attach_money, size: 16), SizedBox(width: 6), Text("RM ${b['BasePrice']}")]),
          Row(children: [Icon(Icons.person, size: 16), SizedBox(width: 6), Text("${b['ProviderName']} | ${b['SP_UserID']}")]),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (showReviewLink)
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LeaveReviewView(bookingId: b['BookingID']),
                      ),
                    );
                  },
                  child: Text(
                    "View",
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      color: Color(0xFF1b3a54),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  border: Border.all(color: statusColor),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  b['BookingStatus'],
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: statusColor, fontWeight: FontWeight.bold),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        title: Text('My Service History'),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 20),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Incoming Bookings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Poppins')),
            SizedBox(height: 10),
            ...incomingBookings.map((b) => _buildBookingCard(b, false)).toList(),
            SizedBox(height: 20),
            Divider(),
            SizedBox(height: 12),
            Text("Completed Bookings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Poppins')),
            SizedBox(height: 10),
            ...completedBookings.map((b) => _buildBookingCard(b, true)).toList(),
          ],
        ),
      ),
    );
  }
}
