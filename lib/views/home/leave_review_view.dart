import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class LeaveReviewView extends StatefulWidget {
  final String bookingId;

  LeaveReviewView({required this.bookingId});

  @override
  _LeaveReviewViewState createState() => _LeaveReviewViewState();
}

class _LeaveReviewViewState extends State<LeaveReviewView> {
  Map<String, dynamic>? bookingData;
  Map<String, dynamic>? serviceData;
  Map<String, dynamic>? providerData;
  Map<String, dynamic>? existingReview;
  int rating = 0;
  final TextEditingController _reviewController = TextEditingController();
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    final bookingDoc = await FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).get();
    if (bookingDoc.exists) {
      bookingData = bookingDoc.data()!;
      final serviceDoc = await FirebaseFirestore.instance.collection('services').doc(bookingData!['ServiceID']).get();
      serviceData = serviceDoc.data();
      final spDoc = await FirebaseFirestore.instance.collection('users').doc(bookingData!['UserID_SP']).get();
      providerData = spDoc.data();

      final ratingQuery = await FirebaseFirestore.instance
          .collection('ratings')
          .where('BookingID', isEqualTo: widget.bookingId)
          .where('FromUserID', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .get();

      if (ratingQuery.docs.isNotEmpty) {
        existingReview = ratingQuery.docs.first.data();
        _reviewController.text = existingReview!['Comment'];
        rating = existingReview!['Score'];
      }
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> submitReview() async {
    if (rating == 0 || _reviewController.text.trim().isEmpty) return;

    await FirebaseFirestore.instance.collection('ratings').add({
      'BookingID': widget.bookingId,
      'FromUserID': FirebaseAuth.instance.currentUser!.uid,
      'ToUserID': bookingData!['UserID_SP'],
      'Score': rating,
      'Comment': _reviewController.text.trim(),
      'Timestamp': FieldValue.serverTimestamp(),
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || bookingData == null || serviceData == null || providerData == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Leave Review')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final formattedDate = DateFormat('dd-MM-yyyy').format(DateTime.parse(bookingData!['Date']));
    final serviceName = serviceData!['ServiceName'] ?? 'Service';
    final providerName = providerData!['UName'] ?? 'Provider';
    final providerId = providerData!['UserID'] ?? '';
    final startTime = bookingData!['StartTime'];
    final endTime = bookingData!['EndTime'];
    final package = bookingData!['PackageID'] ?? 'None';
    final price = serviceData!['BasePrice']?.toStringAsFixed(2) ?? '0.00';

    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Leave Review', style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('Completed', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formattedDate, style: TextStyle(fontSize: 14)),
                    Text("$startTime - $endTime", style: TextStyle(fontSize: 14)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFFfcfaf5),
                border: Border.all(color: Colors.black, width: 2.0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    "How was your experience with $providerName?",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) => IconButton(
                      icon: Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 30,
                      ),
                      onPressed: existingReview != null ? null : () => setState(() => rating = index + 1),
                    )),
                  ),
                  TextField(
                    controller: _reviewController,
                    enabled: existingReview == null,
                    maxLength: 600,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "How was your experience?",
                      contentPadding: EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(width: 1.5),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  if (existingReview == null)
                    ElevatedButton(
                      onPressed: submitReview,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF1b3a54),
                        padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text("Submit", style: TextStyle(fontSize: 16)),
                    )
                ],
              ),
            ),
            SizedBox(height: 24),
            Divider(),
            SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text("Overview", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            SizedBox(height: 10),
            Text("$serviceName | ${bookingData!['BookingID']}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 6),
            Text("Date: $formattedDate", style: TextStyle(fontSize: 15)),
            Text("Package: $package", style: TextStyle(fontSize: 15)),
            Text("Time: $startTime - $endTime", style: TextStyle(fontSize: 15)),
            Text("Total: RM $price", style: TextStyle(fontSize: 15)),
            Text("Service Provider: $providerName | $providerId", style: TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
  }
}
