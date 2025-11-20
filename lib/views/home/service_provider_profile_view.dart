import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';


class ServiceProviderProfileView extends StatefulWidget {
  const ServiceProviderProfileView({Key? key}) : super(key: key);

  @override
  _ServiceProviderProfileViewState createState() => _ServiceProviderProfileViewState();
}

class _ServiceProviderProfileViewState extends State<ServiceProviderProfileView> {
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool isLoading = true;
  bool isEditing = false;
  bool isAvailable = false;
  double avgRating = 0.0;
  List<Map<String, dynamic>> reviews = [];
  Map<String, dynamic>? userData;
  List<Map<String, dynamic>> categories = [];
  String? selectedCategoryID;
  File? selectedFile;
  List<Map<String, dynamic>> myCertificates = [];
  final _chatLinkController = TextEditingController();
  final List<String> malaysiaBanks = [
    'Maybank',
    'CIMB Bank',
    'Public Bank',
    'RHB Bank',
    'Hong Leong Bank',
    'Bank Islam',
    'Bank Rakyat',
    'AmBank',
    'UOB Malaysia',
    'HSBC Malaysia',
    'OCBC Bank',
    'Standard Chartered',
  ];

  final _bankAccController = TextEditingController();
  String? selectedBankProvider;



  @override
  void initState() {
    super.initState();
    _fetchData();
    fetchCategories();
    fetchMyCertificates();
  }

  Future<void> fetchCategories() async {
    final snapshot = await FirebaseFirestore.instance.collection('service_category').get();
    setState(() {
      categories = snapshot.docs.map((doc) => {
        'id': doc.id,
        'name': doc['ServiceCatName'],
      }).toList();
    });
  }

  Future<void> fetchMyCertificates() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final certs = await FirebaseFirestore.instance
        .collection('certificates')
        .where('UserID_SP', isEqualTo: uid)
        .get();

    setState(() {
      myCertificates = certs.docs.map((doc) => doc.data()).toList();
    });
  }

  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg']);
    if (result != null) {
      setState(() {
        selectedFile = File(result.files.single.path!);
      });
    }
  }

  Future<void> uploadCertificate() async {
    final user = FirebaseAuth.instance.currentUser;
    print("🔐 Uploading as user: ${user?.uid}");

    if (selectedFile == null || selectedCategoryID == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Please select a file and category."))
      );
      return;
    }

    // ✅ INSERT THIS CHECK HERE
    if (!selectedFile!.existsSync()) {
      print("❌ File does not exist: ${selectedFile!.path}");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Selected file no longer exists.")));
      return;
    }
    print("✅ File exists: ${selectedFile!.path}");

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final certID = await generateCertificateID();

      final fileName = selectedFile!.path.split('/').last;
      final storageRef = FirebaseStorage.instance.ref().child('certificates/$certID/$fileName');

      final uploadTask = await storageRef.putFile(
        selectedFile!,
        SettableMetadata(contentType: fileName.endsWith('.pdf') ? 'application/pdf' : 'image/jpeg'),
      );

      final fileURL = await uploadTask.ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('certificates').doc(certID).set({
        'CertificateID': certID,
        'UserID_SP': uid,
        'Title': fileName,
        'CertFile': fileURL,
        'DateIssued': DateTime.now(),
        'DateApproved': null,
        'Category': selectedCategoryID,
        'AdminID': null,
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("✅ Certificate uploaded.")));
      fetchMyCertificates();

      // Reset state
      setState(() {
        selectedFile = null;
        selectedCategoryID = null;
      });
    } catch (e) {
      print('Upload error: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ Upload failed.")));
    }
  }

  double parseScore(dynamic raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? 0.0;
    return 0.0;
  }



  Future<void> _fetchData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final spDoc = await FirebaseFirestore.instance.collection('serviceprov').doc(user.uid).get();
        final ratingsQuery = await FirebaseFirestore.instance
            .collection('ratings')
            .where('ToUserID', isEqualTo: user.uid)
            .get();

        double totalRating = 0.0;
        List<Map<String, dynamic>> fetchedReviews = [];

        for (var doc in ratingsQuery.docs) {
          final data = doc.data();
          final rate = (data['Score'] as num?)?.toDouble() ?? 0.0;
          totalRating += rate;

          String reviewerName = 'Anonymous';
          final fromUserId = data['FromUserID'];
          if (fromUserId != null) {
            final userSnapshot = await FirebaseFirestore.instance.collection('users').doc(fromUserId).get();
            reviewerName = userSnapshot.data()?['UName'] ?? 'Anonymous';
          }

          fetchedReviews.add({
            'name': reviewerName,
            'rate': rate,
            'comment': data['Comment'],
            'timestamp': (data['Timestamp'] as Timestamp).toDate(),
          });
        }

        double average = ratingsQuery.docs.isNotEmpty
            ? totalRating / ratingsQuery.docs.length
            : 0.0;

        await FirebaseFirestore.instance.collection('serviceprov').doc(user.uid).update({
          'AvgRate': average,
        });

        setState(() {
          userData = userDoc.data();
          _phoneController.text = userData?['UPhoneNo'] ?? '';
          _addressController.text = userData?['UAddress'] ?? '';
          isAvailable = spDoc['AvailStatus'] ?? false;
          _bankAccController.text = spDoc['BankAccNo'] ?? '';
          selectedBankProvider = spDoc['BankProvider'];
          avgRating = average;
          reviews = fetchedReviews;
          isLoading = false;
          _chatLinkController.text = spDoc.data()?['DirectChatLink'] ?? '';

        });
      } catch (e) {
        print('Error in _fetchData: $e');
        setState(() => isLoading = false); // fail gracefully
      }
    }
  }

  Future<String> generateCertificateID() async {
    final counterRef = FirebaseFirestore.instance.collection('counters').doc('cert_counter');
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(counterRef);
      int current = snapshot['current'] ?? 0;
      int next = current + 1;
      final padded = next.toString().padLeft(3, '0');
      final newID = 'CERT$padded';

      transaction.update(counterRef, {'current': next});
      return newID;
    });
  }

  InputDecoration uniformInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Future<void> _saveProfileChanges() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_bankAccController.text.isEmpty || selectedBankProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Please fill in your bank account details."),
      ));
      return;
    }

    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'UPhoneNo': _phoneController.text.trim(),
        'UAddress': _addressController.text.trim(),

      });

      await FirebaseFirestore.instance.collection('serviceprov').doc(user.uid).update({
        'DirectChatLink': _chatLinkController.text.trim(),
        'BankAccNo': _bankAccController.text.trim(),
        'BankProvider': selectedBankProvider,
      });

      setState(() {
        userData!['UPhoneNo'] = _phoneController.text;
        userData!['UAddress'] = _addressController.text;
        isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Profile updated successfully")),
      );
    }
  }

  Future<void> _toggleAvailability(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('serviceprov').doc(user.uid).update({
        'AvailStatus': value,
      });
      setState(() => isAvailable = value);
    }
  }

  Widget certificationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 20),
        Text("Certifications", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: pickFile,
              icon: Icon(Icons.upload_file , color: Colors.white,),
              label: Text("Upload"),
            ),
            SizedBox(width: 10),
            DropdownButton<String>(
              hint: Text("Category"),
              value: selectedCategoryID,
              items: categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat['id'] as String,
                  child: Text(cat['name']),
                );
              }).toList(),
              onChanged: (val) => setState(() => selectedCategoryID = val),
            ),
          ],
        ),
        if (selectedFile != null)
          Text("Selected: ${selectedFile!.path.split('/').last}"),
        SizedBox(height: 10),
        ElevatedButton(onPressed: uploadCertificate, child: Text("Submit")),
        ...myCertificates.map((cert) => Container(
          padding: EdgeInsets.all(10),
          margin: EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(cert['Title'] ?? '-'),
              Text("Date Issued: ${DateFormat('dd/MM/yyyy').format((cert['DateIssued'] as Timestamp).toDate())}"),
              Text("Approved: ${cert['DateApproved'] != null ? DateFormat('dd/MM/yyyy').format((cert['DateApproved'] as Timestamp).toDate()) : '-'}"),
              Text("Category: ${cert['Category']}"),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    final url = cert['CertFile'];
                    await launchUrl(Uri.parse(url));
                  },
                  child: Text("View"),
                ),
              )
            ],
          ),
        ))
      ],
    );
  }


  @override
  Widget build(BuildContext context) {

      if (isLoading || userData == null) {
        return Scaffold(
          backgroundColor: Color(0xFFfcfaf5),
          body: Center(child: CircularProgressIndicator()),
        );
      }

    final userId = userData!['UserID'] ?? FirebaseAuth.instance.currentUser!.uid;
    final email = userData!['UEmail'] ?? '-';
    final name = userData!['UName'] ?? '-';
      final roles = userData!['URole'] is List
          ? (userData!['URole'] as List).join(" | ")
          : userData!['URole'] ?? '-';
      return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  color: Color(0xFF1B3A54),
                  height: 270,
                ),
                Positioned(
                  top: 105,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundImage: AssetImage('assets/profile.png'),
                      ),
                      SizedBox(height: 8),
                      Text(userId, style: TextStyle(color: Colors.white, fontSize: 16)),
                      Text(name, style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(roles, style: TextStyle(color: Colors.white70, fontSize: 14)),
                      SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 12),
                  Text("Basic Information", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  _infoRow(Icons.email, "Email", email),
                  _infoRow(Icons.phone, "Phone", isEditing ? null : userData!['UPhoneNo']),
                  if (isEditing)
                    TextField(controller: _phoneController,),

                  _infoRow(Icons.location_on, "Address", isEditing ? null : userData!['UAddress']),
                  if (isEditing) TextField(controller: _addressController),
                  SizedBox(height: 16),
                  Divider(),
                  SizedBox(height: 16),
                  Text("Bank Details", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  SizedBox(height: 6),
                  Text("These are needed for withdrawal requests.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  SizedBox(height: 10),

                  TextField(
                    controller: _bankAccController,
                    enabled: isEditing,
                    keyboardType: TextInputType.number,
                    style: TextStyle(fontSize: 16),
                    decoration: uniformInputDecoration("Bank Account No").copyWith(
                      prefixIcon: Icon(Icons.account_balance),
                    ),
                  ),
                  SizedBox(height: 12),
                  Container(
                    height: 56, // ⬅️ Match typical TextField height
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedBankProvider,
                        hint: Text("Choose your bank", style: TextStyle(fontSize: 16)),
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down),
                        items: malaysiaBanks.map((bank) {
                          return DropdownMenuItem<String>(
                            value: bank,
                            child: Text(bank, style: TextStyle(fontSize: 16)),
                          );
                        }).toList(),
                        onChanged: isEditing ? (val) => setState(() => selectedBankProvider = val) : null,
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Divider(),

                  SizedBox(height: 16),
                  Text("Direct Chat", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  SizedBox(height: 6),
                  Text("Add link to your direct chat to enable communication with clients.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  SizedBox(height: 6),
                  TextField(
                    controller: _chatLinkController,
                    enabled: isEditing,
                    style: TextStyle(fontSize: 16),
                    decoration: uniformInputDecoration("Direct Chat").copyWith(
                      hintText: "e.g. https://t.me/yourusername",
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),

                  SizedBox(height: 16),
                  Divider(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Availability", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      Switch(
                        value: isAvailable,
                        onChanged: _toggleAvailability,
                        activeColor: Color(0xFF1B3A54),
                      ),
                    ],
                  ),
                  Text("When this is turned on, you will be marked as available for your clients.",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  SizedBox(height: 16),
                  Divider(),
                  SizedBox(height: 16),
                  Text("Ratings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  SizedBox(height: 8),
                  Text(" \u2605 Average Rating: ${avgRating.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

                  ...reviews.map((r) => Container(
                    decoration: BoxDecoration(
                      color: Color(0xFFfcfaf5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    margin: EdgeInsets.symmetric(vertical: 6),
                    padding: EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(r['name'], style: TextStyle(fontWeight: FontWeight.bold)),

                            Text(DateFormat('dd-MM-yyyy h:mma').format(r['timestamp']), style: TextStyle(fontSize: 10)),
                          ],
                        ),
                        Row(
                          children: List.generate(5, (i) => Icon(
                            i < ((r['rate']) ?? 0) ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 16,
                          )),
                        ),


                        SizedBox(height: 4),
                        Text(r['comment'] ?? '')
                      ],
                    ),
                  )),

                  SizedBox(height: 12),
                  Divider(),
                  certificationsSection(),
                  SizedBox(height: 12),
                  Divider(),
                  SizedBox(height: 12),
                  if (isEditing)
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF1B3A54),
                              foregroundColor: Color(0xFFfcfaf5),
                              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: TextStyle(
                                fontSize: 16,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            onPressed: _saveProfileChanges,
                            child: Text("Save"),
                          ),
                          SizedBox(width: 16),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Color(0xFF1B3A54),
                              side: BorderSide(color: Color(0xFF1B3A54)),
                              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: TextStyle(
                                fontSize: 16,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            onPressed: () => setState(() => isEditing = false),
                            child: Text("Cancel"),
                          ),
                        ],
                      ),
                    )

                ],
              ),
            ),
          ],
        ),
      ),
        appBar: AppBar(
          title: Text('My Profile', style: TextStyle(color: Colors.white, fontFamily: 'Poppins')),
          backgroundColor: Color(0xFF1B3A54),
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              icon: Icon(isEditing ? Icons.cancel : Icons.edit, color: Colors.white),
              onPressed: () => setState(() => isEditing = !isEditing),
            ),
          ],
        ),

        extendBodyBehindAppBar: true,
      backgroundColor: Color(0xFFfcfaf5),
    );
  }

  Widget _infoRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[700]),
          SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              if (value != null) Text(value, style: TextStyle(fontSize: 13)),
            ],
          )
        ],
      ),
    );
  }
}
