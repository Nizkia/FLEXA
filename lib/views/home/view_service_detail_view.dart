import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ViewServiceDetailView extends StatefulWidget {
  final String serviceId;

  ViewServiceDetailView({required this.serviceId});

  @override
  _ViewServiceDetailViewState createState() => _ViewServiceDetailViewState();
}

class _ViewServiceDetailViewState extends State<ViewServiceDetailView> {
  Map<String, dynamic>? serviceData;
  List<Map<String, dynamic>> packages = [];
  bool isLoading = true;
  bool isEditMode = false;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _serviceNameController;
  late TextEditingController _descriptionController;
  late TextEditingController _basePriceController;
  late TextEditingController _durationController;


  @override
  void initState() {
    super.initState();
    _fetchServiceAndPackages();
  }

  Future<void> _fetchServiceAndPackages() async {
    try {
      final serviceDoc = await FirebaseFirestore.instance
          .collection('services')
          .doc(widget.serviceId)
          .get();

      if (serviceDoc.exists) {
        serviceData = serviceDoc.data();

        // ✅ Move controller initialization here AFTER serviceData is loaded
        _serviceNameController = TextEditingController(text: serviceData!['ServiceName']);
        _descriptionController = TextEditingController(text: serviceData!['ServiceDescription']);
        _basePriceController = TextEditingController(text: serviceData!['BasePrice'].toString());
        _durationController = TextEditingController(text: serviceData!['Duration'].toString());

        final pkgSnapshot = await FirebaseFirestore.instance
            .collection('packages')
            .where('ServiceID', isEqualTo: widget.serviceId.trim())
            .get();

        packages = pkgSnapshot.docs.map((doc) => doc.data()).toList();
      }

      setState(() => isLoading = false);
    } catch (e) {
      print("Error loading service details: $e");
      setState(() => isLoading = false);
    }
  }


  Future<void> _updateServiceDetails() async {
    try {
      await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).update({
        'ServiceName': _serviceNameController.text,
        'ServiceDescription': _descriptionController.text,
        'BasePrice': double.tryParse(_basePriceController.text) ?? 0.0,
        'Duration': int.tryParse(_durationController.text) ?? 60,
      });

      setState(() {
        isEditMode = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Service updated successfully!")),
      );
      _fetchServiceAndPackages(); // refresh
    } catch (e) {
      print("Error updating service: $e");
    }
  }

  void _confirmDeleteService() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete Service"),
        content: Text("Are you sure you want to delete this service? This action cannot be undone."),
        actions: [
          TextButton(
            child: Text("Cancel"),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text("Delete", style: TextStyle(color: Colors.red)),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance.collection('services').doc(widget.serviceId).delete();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Service deleted.")),
              );
              Navigator.pop(context, 'service_deleted');// back to homepage
            },
          ),
        ],
      ),
    );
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

  Widget _buildOperationHours(Map<String, dynamic> hours) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: hours.entries.map((entry) {
        final day = entry.key;
        final timeList = entry.value as List<dynamic>;
        return buildIconRow(Icons.calendar_today, "$day: ${timeList[0]} - ${timeList[1]}");
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        title: Text("Service Details", style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(isEditMode ? Icons.close : Icons.edit),
            onPressed: () {
              setState(() {
                isEditMode = !isEditMode;
              });
            },
          )
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : serviceData == null
          ? Center(child: Text("Service not found.", style: TextStyle(fontFamily: 'Poppins')))
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Service Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
            SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFFfcfaf5),
                border: Border.all(color: Colors.black, width: 1.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isEditMode
                      ? TextFormField(
                    controller: _serviceNameController,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Service Name',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  )
                      : Text(
                    serviceData!['ServiceName'],
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(height: 10),

                  if (serviceData!.containsKey('ServiceDescription'))
                    isEditMode
                        ? TextFormField(
                      controller: _descriptionController,
                      style: TextStyle(fontFamily: 'Poppins'),
                      decoration: InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    )
                        : buildIconRow(Icons.message, serviceData!['ServiceDescription']),
                    SizedBox(height: 8),

                  if (serviceData!.containsKey('BasePrice'))
                    isEditMode
                        ? TextFormField(
                      controller: _basePriceController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(fontFamily: 'Poppins'),
                      decoration: InputDecoration(
                        labelText: 'Base Price (RM)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    )
                        : buildIconRow(Icons.attach_money, "RM ${serviceData!['BasePrice']}"),
                  SizedBox(height: 8),
                  if (serviceData!.containsKey('Duration'))
                    isEditMode
                        ? TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(fontFamily: 'Poppins'),
                      decoration: InputDecoration(
                        labelText: 'Duration (minutes)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    )
                        : buildIconRow(Icons.access_time, "${serviceData!['Duration']} mins"),

                  if (serviceData!.containsKey('OperationHours'))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _buildOperationHours(serviceData!['OperationHours']),
                    ),
                ],

              ),

            ),

            SizedBox(height: 24),
            if (isEditMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton.icon(
                    icon: Icon(Icons.save),
                    label: Text("Save Changes"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF1b3a54),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _updateServiceDetails, // You’ll define this method
                  ),
                  TextButton.icon(
                    icon: Icon(Icons.delete, color: Colors.red),
                    label: Text("Delete Service", style: TextStyle(color: Colors.red)),
                    onPressed: _confirmDeleteService, // You’ll define this method too
                  ),
                ],
              ),
              SizedBox(height: 24),
            ],
            Text("Packages", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
            SizedBox(height: 10),

            if (packages.isEmpty)
              Text("No packages available for this service.", style: TextStyle(fontFamily: 'Poppins'))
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
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _serviceNameController.dispose();
    _descriptionController.dispose();
    _basePriceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

}
