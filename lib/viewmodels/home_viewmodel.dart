import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/service_model.dart';  // make sure this path is correct

class HomeViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ServiceItem> _services = [];

  List<ServiceItem> get services => _services;

  Future<void> fetchServices() async {
    try {
      final servicesSnapshot = await _firestore.collection('services').get();

      List<ServiceItem> fetched = [];

      for (var doc in servicesSnapshot.docs) {
        final service = doc.data();

        // Skip services that are not available
        if (service['isAvailable'] != true) continue;

        // Get ServiceCatID and resolve category name
        String serviceCatID = service['ServiceCatID'];
        String userID = service['UserID_SP'];

        // Get category name
        final categorySnap = await _firestore.collection('service_category').doc(serviceCatID).get();
        final categoryName = categorySnap.exists ? categorySnap['ServiceCatName'] ?? 'Unknown' : 'Unknown';

        // Get provider name
        final userSnap = await _firestore.collection('users').doc(userID).get();
        final providerName = userSnap.exists ? userSnap['UName'] ?? 'Unknown' : 'Unknown';

        // Add to list using resolved values
        fetched.add(ServiceItem(
          serviceId: doc.id,
          serviceName: doc['ServiceName'],
          categoryName: categoryName,
          providerName: providerName,
          userIdSP: userID, // ✅ pass it here
        ));
      }

      _services = fetched;
      notifyListeners();
    } catch (e) {
      print("Error fetching services: $e");
    }
  }

}
