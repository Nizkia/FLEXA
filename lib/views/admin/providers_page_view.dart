import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProvidersPage extends StatefulWidget {
  @override
  _ProvidersPageState createState() => _ProvidersPageState();
}

class _ProvidersPageState extends State<ProvidersPage> {
  List<Map<String, dynamic>> allProviders = [];
  List<Map<String, dynamic>> filteredProviders = [];
  String searchQuery = '';
  String selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    _loadProviders();
  }

  Future<void> _loadProviders() async {
    final providers = await fetchProviders();
    setState(() {
      allProviders = providers;
      filteredProviders = providers;
    });
  }

  void _filterProviders() {
    setState(() {
      filteredProviders = allProviders.where((provider) {
        final matchesStatus = selectedStatus == 'All' ||
            (selectedStatus == 'Available' && provider['AvailStatus'] == true) ||
            (selectedStatus == 'Not Available' && provider['AvailStatus'] == false);
        final matchesSearch = provider['UName']
            .toLowerCase()
            .contains(searchQuery.toLowerCase()) ||
            provider['UEmail']
                .toLowerCase()
                .contains(searchQuery.toLowerCase());

        return matchesStatus && matchesSearch;
      }).toList();
    });
  }

  Widget _buildFilterOptions() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              labelText: 'Search by name or email',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (value) {
              FocusScope.of(context).unfocus();
              searchQuery = value;
              _filterProviders();
            },
          ),
        ),
        SizedBox(width: 12),
        DropdownButton<String>(
          value: selectedStatus,
          onChanged: (value) {
            if (value != null) {
              FocusScope.of(context).unfocus();
              selectedStatus = value;
              _filterProviders();
            }
          },
          items: ['All', 'Available', 'Not Available'].map((status) {
            return DropdownMenuItem<String>(
              value: status,
              child: Text(status),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildProviderList() {
    return ListView.builder(
      itemCount: filteredProviders.length,
      itemBuilder: (context, index) {
        final p = filteredProviders[index];
        final isAvailable = p['AvailStatus'] == true;

        return Card(
          margin: EdgeInsets.symmetric(vertical: 8),
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p['UName'],
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 4),
                      Text(
                        p['UEmail'],
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  flex: 1,
                  child: Text(
                    isAvailable ? 'Available' : 'Not Available',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isAvailable ? Colors.green : Colors.red,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5), // FLEXA background
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54), // FLEXA primary navy
        title: Text('Providers', style: TextStyle(color: Color(0xFFfcfaf5))),
        iconTheme: IconThemeData(color: Color(0xFFfcfaf5)),
        elevation: 0,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildFilterOptions(),
              SizedBox(height: 16),
              Expanded(child: _buildProviderList()),
            ],
          ),
        ),
      ),
    );
  }
}

Future<List<Map<String, dynamic>>> fetchProviders() async {
  final spSnapshot = await FirebaseFirestore.instance.collection('serviceprov').get();
  List<Map<String, dynamic>> providers = [];

  for (var doc in spSnapshot.docs) {
    final spData = doc.data() as Map<String, dynamic>;
    final userID = doc.id;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(userID).get();
    final userData = userDoc.data() as Map<String, dynamic>;

    providers.add({
      'UserID': userID,
      'UName': userData['UName'] ?? '',
      'UEmail': userData['UEmail'] ?? '',
      'AvailStatus': spData['AvailStatus'] ?? false,
    });
  }

  return providers;
}
