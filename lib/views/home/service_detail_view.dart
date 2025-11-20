import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../home/booking_confirmation_page.dart';
import 'sp_public_view.dart';

class ServiceDetailView extends StatefulWidget {
  final String serviceId;
  final String userIdSP;
  const ServiceDetailView({Key? key, required this.serviceId, required this.userIdSP}) : super(key: key);

  @override
  _ServiceDetailViewState createState() => _ServiceDetailViewState();
}

class _ServiceDetailViewState extends State<ServiceDetailView> {
  Map<String, dynamic>? serviceData;
  List<Map<String, dynamic>> packages = [];
  List<Map<String, dynamic>> availableSlots = [];
  List<Map<String, dynamic>> relatedServices = [];
  List<Map<String, dynamic>> serviceReviews = [];
  String? serviceCategoryName;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchServiceDetails();
    fetchAvailableTimeSlots();
    fetchServiceReviews();
  }

  Future<void> fetchServiceDetails() async {
    final serviceDoc = await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).get();

    if (serviceDoc.exists) {
      final data = serviceDoc.data()!;
      final serviceCatID = data['ServiceCatID'];

      setState(() {
        serviceData = data;
      });

      final categoryDoc = await FirebaseFirestore.instance.collection('service_category').doc(serviceCatID).get();

      if (categoryDoc.exists) {
        setState(() {
          serviceCategoryName = categoryDoc.data()!['ServiceCatName'] ?? '-';
        });
      }

      await fetchRelatedServices(serviceCatID);

      final pkgSnapshot = await FirebaseFirestore.instance
          .collection('packages')
          .where('ServiceID', isEqualTo: widget.serviceId.trim())
          .get();

      setState(() {
        packages = pkgSnapshot.docs.map((doc) => doc.data()).toList();
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchAvailableTimeSlots() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('services')
        .doc(widget.serviceId)
        .collection('TimeSlots')
        .where('isBooked', isEqualTo: false)
        .get();

    setState(() {
      availableSlots = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'Date': data['Date'],
          'StartTime': data['StartTime'],
          'EndTime': data['EndTime'],
          'PackageName': data['PackageName'],
          'PkgDuration': data['PkgDuration'],
        };
      }).toList();
    });
  }

  Future<void> fetchRelatedServices(String categoryId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('services')
        .where('ServiceCatID', isEqualTo: categoryId)
        .get();

    setState(() {
      relatedServices = snapshot.docs
          .where((doc) => doc.id != widget.serviceId)
          .map((doc) => {
        'ServiceName': doc['ServiceName'],
        'ServiceID': doc.id,
      })
          .toList();
    });
  }

  Future<void> fetchServiceReviews() async {
    final bookingSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('ServiceID', isEqualTo: widget.serviceId)
        .get();

    final bookingIds = bookingSnapshot.docs.map((doc) => doc.id).toList();
    if (bookingIds.isEmpty) return;

    final ratingSnapshot = await FirebaseFirestore.instance
        .collection('ratings')
        .where('BookingID', whereIn: bookingIds.take(10).toList())
        .get();

    List<Map<String, dynamic>> temp = [];

    for (var doc in ratingSnapshot.docs) {
      var data = doc.data();
      final reviewerDoc = await FirebaseFirestore.instance.collection('users').doc(data['FromUserID']).get();
      final reviewerName = reviewerDoc.data()?['UName'] ?? 'User';

      temp.add({
        'Comment': data['Comment'],
        'Score': data['Score'],
        'ReviewerName': reviewerName,
        'Timestamp': data['Timestamp'],
      });
    }

    setState(() {
      serviceReviews = temp;
    });
  }

  Widget buildIconRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.black),
          SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontFamily: 'Poppins'))),
        ],
      ),
    );
  }

  Widget buildReviewCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 24),
        Text("What people say", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
        SizedBox(height: 10),
        serviceReviews.isEmpty
            ? Text("No reviews yet.", style: TextStyle(fontFamily: 'Poppins'))
            : Container(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: serviceReviews.length,
            itemBuilder: (context, index) {
              final r = serviceReviews[index];
              final formatted = r['Timestamp'] != null
                  ? DateFormat('dd-MM-yyyy h:mma').format((r['Timestamp'] as Timestamp).toDate()).toLowerCase()
                  : 'No date';
              return Container(
                width: 260,
                margin: EdgeInsets.only(right: 12),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFFfcfaf5),
                  border: Border.all(color: Colors.black, width: 1.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) => Icon(
                        i < (r['Score'] ?? 0) ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 20,
                      )),
                    ),
                    SizedBox(height: 8),
                    Text(
                      r['Comment'] ?? '',
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13),
                    ),
                    SizedBox(height: 6),
                    Text(r['ReviewerName'] ?? '-', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    Text(formatted, style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Color(0xFF1B3A54);
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        backgroundColor: primaryColor,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text(
          serviceData?['ServiceName'] ?? 'Service Detail',
          style: TextStyle(
            fontFamily: 'Poppins',
            color: Colors.white,
          ),
        ),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Category", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              SizedBox(height: 4),
              Text(serviceCategoryName ?? '-', style: TextStyle(fontFamily: 'Poppins')),
              SizedBox(height: 16),

              if (serviceData != null) ...[
                if (serviceData!.containsKey('ServiceDescription'))
                  buildIconRow(Icons.message, serviceData!['ServiceDescription']),
                if (serviceData!.containsKey('BasePrice'))
                  buildIconRow(Icons.attach_money, "RM ${serviceData!['BasePrice'].toStringAsFixed(2)}"),
                if (serviceData!.containsKey('Duration'))
                  buildIconRow(Icons.access_time, "${serviceData!['Duration']} mins"),
                if (serviceData!.containsKey('OperationHours'))
                  ...List.generate((serviceData!['OperationHours'] as Map).length, (index) {
                    final day = serviceData!['OperationHours'].keys.elementAt(index);
                    final time = serviceData!['OperationHours'][day];
                    return buildIconRow(Icons.calendar_today, "$day: $time");
                  }),
              ],

              SizedBox(height: 24),
              Text("Packages", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              SizedBox(height: 10),
              if (packages.isEmpty)
                Text("No packages available.", style: TextStyle(fontFamily: 'Poppins'))
              else
                Column(
                  children: packages.map((pkg) {
                    return Container(
                      margin: EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFfcfaf5),
                        border: Border.all(color: Colors.black, width: 1.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pkg['PackageName'],
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black)),
                          SizedBox(height: 8),
                          buildIconRow(Icons.description, pkg['Description']),
                          buildIconRow(Icons.access_time, "${pkg['Duration']} mins"),
                          buildIconRow(Icons.attach_money, "RM ${pkg['PkgPrice'].toStringAsFixed(2)}"),
                        ],
                      ),
                    );
                  }).toList(),
                ),

              SizedBox(height: 24),
              Text("Available Time Slots", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              SizedBox(height: 10),
              availableSlots.isEmpty
                  ? Text("No available slots.", style: TextStyle(fontFamily: 'Poppins'))
                  : Column(
                children: availableSlots.map((slot) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingConfirmationPage(
                            serviceId: widget.serviceId,
                            slot: slot,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFfcfaf5),
                        border: Border.all(color: Colors.black, width: 1.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("${slot['StartTime']} - ${slot['EndTime']}",
                              style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                          SizedBox(height: 4),
                          Text("Date: ${slot['Date']}", style: TextStyle(fontFamily: 'Poppins')),
                          Text("Package: ${slot['PackageName']}", style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              buildReviewCards(),

              SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ServiceProviderPublicView(uid: widget.userIdSP),
                    ),
                  );
                },
                child: Text(
                  "View Provider Profile",
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),

              if (relatedServices.isNotEmpty) ...[
                SizedBox(height: 32),
                Text("More services like this", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                SizedBox(height: 10),
                ...relatedServices.map((service) => InkWell(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceDetailView(serviceId: service['ServiceID'], userIdSP: widget.userIdSP),
                      ),
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: 10),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Color(0xFFfcfaf5),
                      border: Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(service['ServiceName'], style: TextStyle(fontFamily: 'Poppins')),
                  ),
                )),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
