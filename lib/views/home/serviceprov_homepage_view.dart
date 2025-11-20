import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flexa_app_nizi/views/home/add_service_view.dart';
import 'package:flexa_app_nizi/views/home/add_time_slot_view.dart';
import 'package:flexa_app_nizi/views/home/view_service_detail_view.dart';
import 'package:flexa_app_nizi/views/home/booking_detail_view.dart';
import 'package:flexa_app_nizi/views/auth/login_view.dart';


class ServiceProvHomePage extends StatefulWidget {
  @override
  _ServiceProvHomePageState createState() => _ServiceProvHomePageState();
}

class _ServiceProvHomePageState extends State<ServiceProvHomePage> {
  String? currentUserDocID;
  Map<String, dynamic>? currentUserData;
  List<Map<String, dynamic>> _services = [];
  bool isLoading = true;
  final double totalRevenue = 520.00;
  final double withdrawableAmount = 300.00;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserDocID().then((_) {
      _loadMyServices();
    });
  }

  Future<void> _loadCurrentUserDocID() async {
    final currentDocID = FirebaseAuth.instance.currentUser?.uid;
    if (currentDocID == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentDocID).get();

    setState(() {
      currentUserDocID = currentDocID;
      currentUserData = userDoc.data(); // store the data for drawer display
    });
  }


  Future<void> _loadMyServices() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('services')
          .where('UserID_SP', isEqualTo: currentUserDocID)
          .get();

      final List<Map<String, dynamic>> loadedServices = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final serviceCatId = data['ServiceCatID'];

        final catSnap = await FirebaseFirestore.instance
            .collection('service_category')
            .doc(serviceCatId)
            .get();
        final categoryName = catSnap.exists ? catSnap['ServiceCatName'] ?? 'Unknown' : 'Unknown';

        loadedServices.add({
          'id': doc.id,
          'name': data['ServiceName'],
          'dateCreated': (data['CreatedDate'] as Timestamp).toDate().toString().split(' ')[0],
          'category': categoryName,
          'rating': data['AvgRate'] ?? 0.0,
        });
      }

      setState(() {
        _services = loadedServices;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading services: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Service Provider Dashboard', style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
      ),
      drawer: Drawer(
        child: Container(
          color: Color(0xFFfcfaf5),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(color: Color(0xFF1b3a54)),
                accountName: Text(currentUserData?['UName'] ?? '-', style: TextStyle(fontFamily: 'Poppins')),
                accountEmail: Text(currentUserData?['UserID'] ?? '-', style: TextStyle(fontFamily: 'Poppins')),
                currentAccountPicture: CircleAvatar(
                  backgroundImage: AssetImage('assets/dummy_profile.png'),
                ),
              ),

              ListTile(
                leading: Icon(Icons.person),
                title: Text('Profile', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () => Navigator.pushNamed(context, '/spProfile'),
              ),
              ListTile(
                leading: Icon(Icons.dashboard),
                title: Text('Dashboard', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: Icon(Icons.attach_money),
                title: Text('Revenue', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () => Navigator.pushNamed(context, '/spRevenue'),
              ),
              ListTile(
                leading: Icon(Icons.logout),
                title: Text('Logout', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => LoginView()), // or RoleSelectorView if needed
                    );
                  }
                },

              ),
            ],
          ),
        ),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Incoming Bookings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins', color: Color(0xFF1b3a54))),
              SizedBox(height: 10),
              currentUserDocID == null
                  ? Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('bookings')
                    .where('UserID_SP', isEqualTo: currentUserDocID)
                    .where('BookingStatus', whereIn: ['Pending', 'Confirmed'])
                    .orderBy('BookingDT', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(child: Text('No data available.', style: TextStyle(fontFamily: 'Poppins')));
                  }

                  final bookings = snapshot.data!.docs;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: bookings.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BookingDetailView(bookingData: data),
                              ),
                            );
                          },
                          child: Container(
                            margin: EdgeInsets.symmetric(horizontal: 8),
                            padding: EdgeInsets.all(12),
                            width: 220,
                            decoration: BoxDecoration(
                              border: Border.all(color: Color(0xFF1b3a54)),
                              borderRadius: BorderRadius.circular(8),
                              color: Color(0xFFfcfaf5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Booking ID: ${data['BookingID']}', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                                Text('Date: ${(data['BookingDT'] as Timestamp).toDate().toLocal().toString().split(' ')[0]}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Service: ${data['ServiceID']}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Package: ${data['PackageID']}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Time: ${data['StartTime']} - ${data['EndTime']}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Status: ${data['BookingStatus']}', style: TextStyle(fontFamily: 'Poppins')),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              Text('Completed Bookings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins', color: Color(0xFF1b3a54))),
              SizedBox(height: 10),
              currentUserDocID == null
                  ? Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('bookings')
                    .where('UserID_SP', isEqualTo: currentUserDocID)
                    .where('BookingStatus', isEqualTo: 'Completed')
                    .orderBy('BookingDT', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(child: Text('No completed bookings.', style: TextStyle(fontFamily: 'Poppins')));
                  }

                  final completedBookings = snapshot.data!.docs;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: completedBookings.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BookingDetailView(bookingData: data),
                              ),
                            );
                          },
                          child: Container(
                            margin: EdgeInsets.symmetric(horizontal: 8),
                            padding: EdgeInsets.all(12),
                            width: 220,
                            decoration: BoxDecoration(
                              border: Border.all(color: Color(0xFF1b3a54)),
                              borderRadius: BorderRadius.circular(8),
                              color: Color(0xFFfcfaf5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Booking ID: ${data['BookingID']}', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                                Text('Date: ${(data['BookingDT'] as Timestamp).toDate().toLocal().toString().split(' ')[0]}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Service: ${data['ServiceID']}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Package: ${data['PackageID']}', style: TextStyle(fontFamily: 'Poppins')),
                                Text('Time: ${data['StartTime']} - ${data['EndTime']}', style: TextStyle(fontFamily: 'Poppins')),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              Text('Your Services', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins', color: Color(0xFF1b3a54))),
              SizedBox(
                height: 340,
                child: _services.isEmpty
                    ? Text('You have not added any services yet.', style: TextStyle(fontFamily: 'Poppins'))
                    : ListView.builder(
                  itemCount: _services.length,
                  itemBuilder: (context, index) {
                    final service = _services[index];
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: Color(0xFF1b3a54)),
                      ),
                      color: Color(0xFFfcfaf5),
                      margin: EdgeInsets.symmetric(vertical: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              title: Text(service['name'], style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Category: ${service['category']}', style: TextStyle(fontFamily: 'Poppins')),
                                  Text('Created: ${service['dateCreated']}', style: TextStyle(fontFamily: 'Poppins')),
                                  Text('Rating: ${service['rating']}', style: TextStyle(fontFamily: 'Poppins')),
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.edit, color: Color(0xFF1b3a54)),
                                onPressed: () {
                                  final result = Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ViewServiceDetailView(serviceId: service['id']),
                                    ),
                                  );
                                  if (result == 'service_deleted') {
                                    _loadMyServices(); // ✅ refresh after deletion
                                  }
                                },
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                icon: Icon(Icons.schedule, color: Color(0xFF1b3a54)),
                                label: Text("Manage Time Slots", style: TextStyle(fontFamily: 'Poppins', color: Color(0xFF1b3a54))),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AddTimeSlotView(serviceId: service['id']),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Divider(thickness: 1.5),
              // SizedBox(height: 8),
              // Text('Revenue Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins', color: Color(0xFF1b3a54))),
              // SizedBox(height: 8),
              // Text('Total Revenue: RM ${totalRevenue.toStringAsFixed(2)}', style: TextStyle(fontFamily: 'Poppins')),
              // Text('Withdrawable Balance: RM ${withdrawableAmount.toStringAsFixed(2)}', style: TextStyle(fontFamily: 'Poppins')),
              SizedBox(height: 16),
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF1b3a54)),
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AddServiceView()),
                    );
                    if (result == 'service_added') {
                      _loadMyServices();
                    }
                  },
                  icon: Icon(Icons.add, color: Color(0xFFfcfaf5)),
                  label: Text('Add New Service', style: TextStyle(fontFamily: 'Poppins')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
