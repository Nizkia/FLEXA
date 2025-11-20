import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ServiceProviderPublicView extends StatefulWidget {
  final String uid;
  const ServiceProviderPublicView({Key? key, required this.uid}) : super(key: key);

  @override
  State<ServiceProviderPublicView> createState() => _ServiceProviderPublicViewState();
}

class _ServiceProviderPublicViewState extends State<ServiceProviderPublicView> {
  bool isLoading = true;
  Map<String, dynamic>? userData;
  double avgRating = 0.0;
  List<Map<String, dynamic>> reviews = [];
  List<Map<String, dynamic>> certificates = [];

  @override
  void initState() {
    super.initState();
    fetchSPProfile();
  }

  Future<void> fetchSPProfile() async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
      final spDoc = await FirebaseFirestore.instance.collection('serviceprov').doc(widget.uid).get();
      final ratingsQuery = await FirebaseFirestore.instance
          .collection('ratings')
          .where('ToUserID', isEqualTo: widget.uid)
          .get();
      final certsQuery = await FirebaseFirestore.instance
          .collection('certificates')
          .where('UserID_SP', isEqualTo: widget.uid)
          .get();

      double totalRating = 0;
      List<Map<String, dynamic>> revs = [];
      for (var doc in ratingsQuery.docs) {
        final data = doc.data();
        totalRating += (data['Score'] ?? 0);
        revs.add({
          'name': data['FromName'] ?? 'Anonymous',
          'comment': data['Comment'] ?? '',
          'rate': data['Score'] ?? 0,
          'timestamp': (data['Timestamp'] as Timestamp).toDate(),
        });
      }

      setState(() {
        userData = userDoc.data();
        avgRating = ratingsQuery.docs.isNotEmpty ? totalRating / ratingsQuery.docs.length : 0.0;
        reviews = revs;
        certificates = certsQuery.docs.map((e) => e.data()).toList();
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching SP public profile: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Color(0xFF1B3A54);
    final bgColor = Color(0xFFfcfaf5);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text("Service Provider", style: TextStyle(color: Colors.white, fontFamily: 'Poppins')),
        iconTheme: IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      backgroundColor: bgColor,
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : userData == null
          ? Center(child: Text("Service Provider not found"))
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: AssetImage('assets/profile.png'),
                  ),
                  SizedBox(height: 8),
                  Text(userData!['UName'] ?? '-', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(userData!['UEmail'] ?? '-', style: TextStyle(fontSize: 14)),
                  if (certificates.isNotEmpty)
                    Container(
                      margin: EdgeInsets.only(top: 6),
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text("Verified Service Provider", style: TextStyle(color: Colors.green.shade800, fontSize: 12)),
                    ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Divider(),
            Text("Average Rating", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 8),
            Text("\u2605 ${avgRating.toStringAsFixed(2)}", style: TextStyle(fontSize: 14)),
            SizedBox(height: 16),
            if (reviews.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Recent Reviews", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ...reviews.map((r) => Container(
                    margin: EdgeInsets.symmetric(vertical: 6),
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white,
                      boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(r['name'], style: TextStyle(fontWeight: FontWeight.w600)),
                            Text(DateFormat('dd-MM-yyyy').format(r['timestamp']), style: TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: List.generate(5, (i) => Icon(
                            i < r['rate'] ? Icons.star : Icons.star_border,
                            size: 16,
                            color: Colors.amber,
                          )),
                        ),
                        SizedBox(height: 4),
                        Text(r['comment']),
                      ],
                    ),
                  ))
                ],
              ),
            SizedBox(height: 24),
            if (certificates.isNotEmpty) ...[
              Text("Certificates", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              SizedBox(height: 8),
              ...certificates.map((c) => Container(
                margin: EdgeInsets.symmetric(vertical: 6),
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: primaryColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c['Title'] ?? '-', style: TextStyle(fontWeight: FontWeight.w600)),
                    SizedBox(height: 4),
                    Text("Issued: ${DateFormat('dd-MM-yyyy').format((c['DateIssued'] as Timestamp).toDate())}"),
                    Text("Category: ${c['Category']}")
                  ],
                ),
              )),
            ]
          ],
        ),
      ),
    );
  }
}
