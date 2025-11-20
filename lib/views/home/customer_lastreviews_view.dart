import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CustomerLastReviewsView extends StatefulWidget {
  @override
  _CustomerLastReviewsViewState createState() => _CustomerLastReviewsViewState();
}

class _CustomerLastReviewsViewState extends State<CustomerLastReviewsView> {
  List<Map<String, dynamic>> reviews = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchReviews();
  }

  Future<void> fetchReviews() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ratingSnap = await FirebaseFirestore.instance
        .collection('ratings')
        .where('FromUserID', isEqualTo: user.uid)
        .get();

    List<Map<String, dynamic>> temp = [];

    for (var doc in ratingSnap.docs) {
      var data = doc.data();
      data['RatingID'] = doc.id;

      // ✅ Check if BookingID exists
      final bookingId = data['BookingID'];
      if (bookingId == null) continue;

      // ✅ Fetch Booking Data
      final bookingDoc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .get();
      final bookingData = bookingDoc.data();
      if (bookingData == null || bookingData['ServiceID'] == null) continue;

      // ✅ Fetch Service Data
      final serviceDoc = await FirebaseFirestore.instance
          .collection('services')
          .doc(bookingData['ServiceID'])
          .get();
      final serviceData = serviceDoc.data();
      if (serviceData == null) continue;

      // ✅ Fetch SP Info
      if (data['ToUserID'] == null) continue; // <-- ADD THIS SAFETY CHECK

      final spDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(data['ToUserID'])
          .get();
      final spData = spDoc.data();
      if (spData == null) continue;


      // Combine all info into one object to be displayed
      temp.add({
        'ServiceName': serviceData['ServiceName'] ?? 'Unknown',
        'BookingID': bookingId,
        'ProviderName': spData['UName'] ?? 'Unknown',
        'Comment': data['Comment'] ?? '',
        'Score': data['Score'] ?? 0,
        'Timestamp': data['Timestamp'],
      });

    }


    setState(() {
      reviews = temp;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
        title: Text("My Reviews", style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: reviews.length,
        itemBuilder: (context, index) {
          final r = reviews[index];
          return Container(
            margin: EdgeInsets.only(bottom: 16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFFfcfaf5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['ServiceName'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Poppins')),
                SizedBox(height: 2),
                Text("Booking ID: ${r['BookingID']}", style: TextStyle(fontSize: 14, fontFamily: 'Poppins')),
                Text("Provider: ${r['ProviderName']}", style: TextStyle(fontSize: 14, fontFamily: 'Poppins')),
                SizedBox(height: 6),
                Row(
                  children: List.generate(5, (i) => Icon(
                    i < (r['Score'] as int) ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 22,
                  )),
                ),
                SizedBox(height: 6),
                Text(r['Comment'], style: TextStyle(fontSize: 15, fontFamily: 'Poppins')),
                SizedBox(height: 6),
                Text(
                  r['Timestamp'] != null
                      ? DateFormat('dd-MM-yyyy h:mma').format((r['Timestamp'] as Timestamp).toDate()).toLowerCase()
                      : 'No date',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),

              ],
            ),
          );
        },
      ),
    );
  }
}
