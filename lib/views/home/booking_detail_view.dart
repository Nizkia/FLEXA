import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BookingDetailView extends StatefulWidget {
  final Map<String, dynamic> bookingData;

  const BookingDetailView({Key? key, required this.bookingData}) : super(key: key);

  @override
  _BookingDetailViewState createState() => _BookingDetailViewState();
}

class _BookingDetailViewState extends State<BookingDetailView> {
  String serviceName = '';
  String packageName = '';
  String customerName = '';
  String customerEmail = '';
  String customerPhone = '';
  String paymentStatus = '';
  bool isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadExtraDetails();
  }

  Future<void> _loadExtraDetails() async {
    final booking = widget.bookingData;
    final serviceId = booking['ServiceID'];
    final packageId = booking['PackageID'];
    final userId = booking['UserID_Cust'];
    final paymentId = booking['PaymentID'];

    // Fetch Service Name
    final serviceSnap = await FirebaseFirestore.instance.collection('services').doc(serviceId).get();
    if (serviceSnap.exists) {
      serviceName = serviceSnap.data()?['ServiceName'] ?? '';
    }

    // Fetch Package Name
    final packageSnap = await FirebaseFirestore.instance
        .collection('services')
        .doc(serviceId)
        .collection('packages')
        .doc(packageId)
        .get();
    if (packageSnap.exists) {
      packageName = packageSnap.data()?['PackageName'] ?? '';
    }

    // Fetch Customer Info
    final userSnap = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    if (userSnap.exists) {
      final user = userSnap.data()!;
      customerName = user['UName'] ?? '';
      customerEmail = user['UEmail'] ?? '';
      customerPhone = user['UPhoneNo'] ?? '';
    }

    // Fetch Payment Info
    final paySnap = await FirebaseFirestore.instance.collection('payments').doc(paymentId).get();
    if (paySnap.exists) {
      paymentStatus = paySnap.data()?['PaymentStatus'] ?? '';
    }

    setState(() {});
  }

  Future<void> _updateBookingStatus(String newStatus) async {
    final bookingId = widget.bookingData['BookingID'];
    try {
      setState(() => isUpdating = true);
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({'BookingStatus': newStatus});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking marked as $newStatus')),
      );

      // Update local state
      setState(() {
        widget.bookingData['BookingStatus'] = newStatus;
        isUpdating = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update booking.')),
      );
      setState(() => isUpdating = false);
    }
  }

  void _confirmAction(String actionLabel, String newStatus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm $actionLabel'),
        content: Text('Are you sure you want to mark this booking as $newStatus?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _updateBookingStatus(newStatus);
            },
            child: Text('Yes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.bookingData;
    final bookingId = booking['BookingID'];
    final bookingDT = (booking['BookingDT'] as Timestamp).toDate();
    final date = booking['Date'];
    final start = booking['StartTime'];
    final end = booking['EndTime'];
    final status = booking['BookingStatus'];
    String formatDate(DateTime date) {
      return "${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}";
    }


    return Scaffold(
      appBar: AppBar(title: Text('Booking Details')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isUpdating
            ? Center(child: CircularProgressIndicator())
            : ListView(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("📋 Booking & Service Details",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                  SizedBox(height: 8),
                  _infoTile("Booking ID", bookingId),
                  _infoTile("Booking Date", formatDate(bookingDT)),
                  _infoTile("Date of Service", formatDate(DateTime.parse(date))),
                  _infoTile("Service", serviceName),
                  _infoTile("Package", packageName),
                  _infoTile("Time", "$start - $end"),
                  _infoTile("Booking Status", status),
                  _infoTile("Payment Status", paymentStatus),
                ],
              ),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("👤 Customer Details",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                  SizedBox(height: 8),
                  _infoTile("Name", customerName),
                  _infoTile("Email", customerEmail),
                  _infoTile("Phone", customerPhone),
                ],
              ),
            ),

            SizedBox(height: 24),
            if (status == 'Pending')
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: Icon(Icons.check, color: Color(0xFFfcfaf5)),
                      label: Text('Confirm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF1b3a54),
                        foregroundColor: Color(0xFFfcfaf5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: TextStyle(fontFamily: 'Poppins'),
                      ),
                      onPressed: () => _confirmAction('Confirmation', 'Confirmed'),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: Icon(Icons.close, color: Color(0xFF1b3a54)),
                      label: Text('Reject'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFfcfaf5),
                        foregroundColor: Color(0xFF1b3a54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: Color(0xFF1b3a54),
                            width: 1.0,
                          ),
                        ),
                        textStyle: TextStyle(fontFamily: 'Poppins'),
                      ),
                      onPressed: () => _confirmAction('Rejection', 'Rejected'),
                    ),
                  ),
                ],
              )
            else if (status == 'Confirmed')
              ElevatedButton.icon(
                icon: Icon(Icons.check_circle, color: Colors.white),
                label: Text('Mark As Complete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:Color(0xFF1b3a54),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: TextStyle(fontFamily: 'Poppins'),
                ),
                onPressed: () => _confirmAction('Completion', 'Completed'),
              ),

          ],
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ", style: TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
