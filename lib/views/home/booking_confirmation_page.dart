import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';


class BookingConfirmationPage extends StatefulWidget {
  final String serviceId;
  final Map<String, dynamic> slot;
  String? serviceName;

  BookingConfirmationPage({
    required this.serviceId,
    required this.slot,
  });

  @override
  State<BookingConfirmationPage> createState() => _BookingConfirmationPageState();
}

class _BookingConfirmationPageState extends State<BookingConfirmationPage> {
  bool bookingConfirmed = false;
  String? paymentID;
  File? _receiptFile;
  bool isUploading = false;
  String? telegramLink;
  String? serviceName;

  @override
  void initState() {
    super.initState();
    _fetchTelegramLink();
    _fetchServiceName();
  }

  Future<void> _fetchServiceName() async {
    final doc = await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).get();
    setState(() {
      serviceName = doc.data()?['ServiceName'] ?? '-';
    });
  }

  Future<void> _fetchTelegramLink() async {
    final serviceDoc = await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).get();
    final serviceProviderId = serviceDoc.data()?['UserID_SP'];

    if (serviceProviderId != null) {
      final spDoc = await FirebaseFirestore.instance.collection('serviceprov').doc(serviceProviderId).get();
      setState(() {
        telegramLink = spDoc.data()?['DirectChatLink'];
      });
    }
  }


  Future<void> _confirmBooking() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw "User not logged in";

      final serviceDoc = await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).get();
      final serviceProviderId = serviceDoc.data()?['UserID_SP'];
      final serviceNameFromDB = serviceDoc.data()?['ServiceName'] ?? '';
      if (serviceProviderId == user.uid) throw "You cannot book your own service.";

      final bookingCounterRef = FirebaseFirestore.instance.collection('counters').doc('booking_counter');
      final paymentCounterRef = FirebaseFirestore.instance.collection('counters').doc('payment_counter');

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final bookingSnap = await transaction.get(bookingCounterRef);
        final paymentSnap = await transaction.get(paymentCounterRef);

        int newBookingNum = (bookingSnap.data()?['current'] ?? 0) + 1;
        int newPaymentNum = (paymentSnap.data()?['current'] ?? 0) + 1;

        final bookingID = 'BK${newBookingNum.toString().padLeft(5, '0')}';
        final newPaymentID = 'PM${newPaymentNum.toString().padLeft(5, '0')}';

        paymentID = newPaymentID;

        transaction.set(bookingCounterRef, {'current': newBookingNum}, SetOptions(merge: true));
        transaction.set(paymentCounterRef, {'current': newPaymentNum}, SetOptions(merge: true));

        final paymentRef = FirebaseFirestore.instance.collection('payments').doc(newPaymentID);
        transaction.set(paymentRef, {
          'PaymentID': newPaymentID,
          'PaymentDate': null,
          'Amount': null,
          'PayMethod': null,
          'PaymentStatus': 'AwaitingVerification',
        });

        final bookingRef = FirebaseFirestore.instance.collection('bookings').doc(bookingID);
        transaction.set(bookingRef, {
          'BookingID': bookingID,
          'UserID_Cust': user.uid,
          'UserID_SP': serviceProviderId,
          'ServiceID': widget.serviceId,
          'ServiceName': serviceNameFromDB,
          'PackageID': widget.slot['PackageID'],
          'BookingDT': Timestamp.now(),
          'BookingStatus': 'Pending',
          'PaymentID': newPaymentID,
          'StartTime': widget.slot['StartTime'],
          'EndTime': widget.slot['EndTime'],
          'Date': widget.slot['Date'],
          'PkgDuration': widget.slot['PkgDuration'],
        });

        final slotRef = FirebaseFirestore.instance
            .collection('services')
            .doc(widget.serviceId)
            .collection('TimeSlots')
            .doc(widget.slot['id']);
        transaction.update(slotRef, {'isBooked': true});
      });

      setState(() {
        bookingConfirmed = true;
      });

      FirebaseFirestore.instance
          .collection('payments')
          .doc(paymentID)
          .snapshots()
          .listen((doc) {
        final status = doc.data()?['PaymentStatus'];
        if (status == 'Confirmed') {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("✅ Your payment has been approved! Booking confirmed."))
          );
        } else if (status == 'Rejected') {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("❌ Your payment was rejected. Please re-upload a valid receipt."))
          );
        }
      });


      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Booking created. Please upload payment.")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Booking failed: $e")));
    }
  }


  ButtonStyle buttonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: Color(0xFF1b3a54),
      foregroundColor: Color(0xFFfcfaf5),
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: TextStyle(fontSize: 16, fontFamily: 'Poppins'),
    );
  }

  String formatDate(String dateStr) {
    try {
      final parts = dateStr.split("-");
      return "${parts[2]}-${parts[1]}-${parts[0]}";
    } catch (_) {
      return dateStr;
    }
  }


  Future<void> _pickAndUploadReceipt() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && paymentID != null) {
      final file = File(result.files.single.path!);
      setState(() => isUploading = true);

      final fileName = result.files.single.name;
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('receipts/$paymentID/$fileName');

      await storageRef.putFile(
        file,
        SettableMetadata(contentType: 'application/pdf'),
      );

      final receiptURL = await storageRef.getDownloadURL();

      final serviceDoc = await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).get();
      final basePrice = serviceDoc.data()?['BasePrice'];
      final packagePrice = widget.slot['PkgPrice'];

      await FirebaseFirestore.instance.collection('payments').doc(paymentID).update({
        'ReceiptURL': receiptURL,
        'PaymentStatus': 'AwaitingVerification',
        'PaymentDate': Timestamp.now(),
        'PayMethod': 'ManualTransfer',
        'Amount': packagePrice ?? basePrice ?? 0,
      });

      setState(() {
        _receiptFile = file;
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("📄 PDF receipt uploaded. Awaiting admin verification.")),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Confirm Booking", style: TextStyle(fontFamily: 'Poppins', color:Color(0xFFfcfaf5))),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      backgroundColor: Color(0xFFfcfaf5),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!bookingConfirmed) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Service ID: ${widget.serviceId} | ${serviceName ?? '-'}",
                      style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Package: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: widget.slot['PackageName'], style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Date: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: formatDate(widget.slot['Date']), style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Time: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: "${widget.slot['StartTime']} - ${widget.slot['EndTime']}", style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Duration: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: "${widget.slot['PkgDuration']} minutes", style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),
              if (telegramLink != null && telegramLink!.contains("t.me/")) ...[
                Center(
                  child: ElevatedButton.icon(
                    style: buttonStyle(),
                    onPressed: () async {
                      final username = telegramLink!.split("t.me/").last;
                      final tgUri = Uri.parse("tg://resolve?domain=$username");
                      final webUri = Uri.parse("https://t.me/$username");

                      if (await canLaunchUrl(tgUri)) {
                        await launchUrl(tgUri, mode: LaunchMode.externalApplication);
                      } else if (await canLaunchUrl(webUri)) {
                        await launchUrl(webUri, mode: LaunchMode.externalApplication);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("🚫 Cannot open Telegram link.")));
                      }
                    },
                    icon: Icon(Icons.chat, color: Color(0xFFfcfaf5)),
                    label: Text("Chat with Service Provider"),
                  ),
                ),
                SizedBox(height: 12),
              ],
              Center(
                child: ElevatedButton(
                  style: buttonStyle(),
                  onPressed: _confirmBooking,
                  child: Text("Make a Booking"),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Service ID: ${widget.serviceId} | ${serviceName ?? '-'}",
                      style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Package: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: widget.slot['PackageName'], style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Date: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: formatDate(widget.slot['Date']), style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Time: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: "${widget.slot['StartTime']} - ${widget.slot['EndTime']}", style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: "Duration: ", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          TextSpan(text: "${widget.slot['PkgDuration']} minutes", style: TextStyle(fontFamily: 'Poppins')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              if (telegramLink != null && telegramLink!.contains("t.me/"))
                Center(
                  child: ElevatedButton.icon(
                    style: buttonStyle(),
                    onPressed: () async {
                      final username = telegramLink!.split("t.me/").last;
                      final tgUri = Uri.parse("tg://resolve?domain=$username");
                      final webUri = Uri.parse("https://t.me/$username");

                      if (await canLaunchUrl(tgUri)) {
                        await launchUrl(tgUri, mode: LaunchMode.externalApplication);
                      } else {
                        await launchUrl(webUri, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: Icon(Icons.chat, color: Color(0xFFfcfaf5)),
                    label: Text("Chat with Service Provider"),
                  ),
                ),
              SizedBox(height: 24),
              Text("Please make a payment to confirm your booking", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 16)),
              SizedBox(height: 10),
              Center (
                child:Image.asset('assets/flexa_qr_dummy.png', width: 200),
              ),
              SizedBox(height: 10),
              Center(child: Text("FLEXA TECHNOLOGIZE SDN BHD", style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold))),
              SizedBox(height: 20),
              isUploading
                  ? Center(child: CircularProgressIndicator())
                  : Center(
    child: Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: buttonStyle(),
                    onPressed: _pickAndUploadReceipt,
                    icon: Icon(Icons.upload_file, color: Color(0xFFfcfaf5)),
                    label: Text(_receiptFile == null ? "Upload Receipt" : "Re-upload"),
                  ),
                  if (_receiptFile != null)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: Color(0xFF1b3a54)),
                        textStyle: TextStyle(fontFamily: 'Poppins'),
                      ),
                      onPressed: () async {
                        final receiptDoc = await FirebaseFirestore.instance.collection('payments').doc(paymentID).get();
                        final receiptURL = receiptDoc.data()?['ReceiptURL'];
                        if (receiptURL != null) {
                          await launchUrl(Uri.parse(receiptURL), mode: LaunchMode.externalApplication);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("No receipt found.")));
                        }
                      },
                      child: Text(
                        "📄 View Uploaded Receipt",
                        style: TextStyle(
                          color: Colors.black,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                ],
              )
              ),
            ],
          ],
        ),
      ),
    );
  }

}

