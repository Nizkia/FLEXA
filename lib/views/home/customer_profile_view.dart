import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CustomerProfileView extends StatefulWidget {
  @override
  _CustomerProfileViewState createState() => _CustomerProfileViewState();
}

class _CustomerProfileViewState extends State<CustomerProfileView> {
  bool isLoading = true;
  bool isEditing = false;
  Map<String, dynamic>? userData;
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          userData = doc.data();
          _phoneController.text = userData?['UPhoneNo'] ?? '';
          _addressController.text = userData?['UAddress'] ?? '';
          isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfileChanges() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'UPhoneNo': _phoneController.text.trim(),
        'UAddress': _addressController.text.trim(),
      });

      setState(() {
        userData!['UPhoneNo'] = _phoneController.text;
        userData!['UAddress'] = _addressController.text;
        isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Profile updated successfully")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("My Profile"),
        actions: [
          IconButton(
            icon: Icon(isEditing ? Icons.cancel : Icons.edit),
            onPressed: () => setState(() => isEditing = !isEditing),
          )
        ],
      ),
      body: isLoading || userData == null
          ? Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Name: ${userData!['UName']}", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text("UserID: ${userData!['UserID'] ?? FirebaseAuth.instance.currentUser!.uid}"),
            Text("Email: ${userData!['UEmail']}"),
            SizedBox(height: 16),

            Text("Phone Number"),
            isEditing ? TextField(controller: _phoneController) : Text(userData!['UPhoneNo'] ?? ''),

            SizedBox(height: 16),
            Text("Address"),
            isEditing ? TextField(controller: _addressController) : Text(userData!['UAddress'] ?? ''),

            SizedBox(height: 16),
            Text("Role: ${userData!['URole'] ?? 'Customer'}"),

            if (isEditing)
              Row(
                children: [
                  ElevatedButton(onPressed: _saveProfileChanges, child: Text("Save")),
                  SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _phoneController.text = userData!['UPhoneNo'];
                      _addressController.text = userData!['UAddress'];
                      isEditing = false;
                    }),
                    child: Text("Cancel"),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}







