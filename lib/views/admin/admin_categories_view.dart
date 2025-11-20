import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCategoriesView extends StatefulWidget {
  const AdminCategoriesView({Key? key}) : super(key: key);

  @override
  State<AdminCategoriesView> createState() => _AdminCategoriesViewState();
}

class _AdminCategoriesViewState extends State<AdminCategoriesView> {
  List<QueryDocumentSnapshot> categories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    final snapshot = await FirebaseFirestore.instance.collection('service_category').get();
    setState(() {
      categories = snapshot.docs;
      isLoading = false;
    });
  }

  Future<void> showAddCategoryDialog() async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Add New Category"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: "Category Name"),
            ),
            TextField(
              controller: descController,
              decoration: InputDecoration(labelText: "Description"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await addCategory(nameController.text.trim(), descController.text.trim());
            },
            child: Text("Add"),
          ),
        ],
      ),
    );
  }

  Future<void> addCategory(String name, String description) async {
    final counterRef = FirebaseFirestore.instance.collection('counters').doc('service_cat_counter');

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final counterSnap = await transaction.get(counterRef);
      int current = counterSnap['current'] ?? 0;
      int next = current + 1;
      final newID = 'SC${next.toString().padLeft(3, '0')}';

      transaction.set(counterRef, {'current': next});
      final newDoc = FirebaseFirestore.instance.collection('service_category').doc(newID);
      transaction.set(newDoc, {
        'ServiceCatID': newID,
        'ServiceCatName': name,
        'ServiceDescription': description,
        'DateCreated': DateTime.now(),
      });
    });

    fetchCategories();
  }

  Future<void> deleteCategory(String docId) async {
    await FirebaseFirestore.instance.collection('service_category').doc(docId).delete();
    fetchCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        title: Text("Manage Categories", style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF1B3A54),
        iconTheme: IconThemeData(color: Color(0xFFfcfaf5)),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: Colors.white),
            onPressed: showAddCategoryDialog,
          )
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: DataTable(
          columns: const [
            DataColumn(label: Text("ID")),
            DataColumn(label: Text("Name")),
            DataColumn(label: Text("Description")),
            DataColumn(label: Text("Actions")),
          ],
          rows: categories.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final id = doc.id; // <- Use document ID as fallback
            final name = data['ServiceCatName'] ?? '-';
            final desc = data['ServiceDescription'] ?? '-';
            return DataRow(cells: [
              DataCell(Text(id)),
              DataCell(Text(name.toString().trim())),
              DataCell(Text(desc.toString().trim())),
              DataCell(Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => deleteCategory(doc.id),
                  ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}
