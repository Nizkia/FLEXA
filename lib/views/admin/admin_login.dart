import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_dashboard.dart';

class AdminLoginPage extends StatefulWidget {
  @override
  _AdminLoginPageState createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _adminIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool isLoading = false;
  String? errorMessage;

  Future<void> _login() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final adminId = _adminIdController.text.trim();
    final inputPassword = _passwordController.text;

    try {
      print("Fetching admin ID: $adminId");

      final doc = await FirebaseFirestore.instance.collection('admins').doc(adminId).get();

      if (!doc.exists) {
        print("Admin document not found.");
        setState(() {
          errorMessage = 'Admin ID not found.';
          isLoading = false;
        });
        return;
      }

      final storedPassword = doc['APassword'];
      print("Stored password: $storedPassword");

      if (storedPassword == inputPassword) {
        print("Login success!");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminDashboard()),
        );
      } else {
        print("Password mismatch.");
        setState(() {
          errorMessage = 'Incorrect password.';
          isLoading = false;
        });
      }
    } catch (e) {
      print("Login error: $e");
      setState(() {
        errorMessage = 'Login failed. Try again.';
        isLoading = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🔹 Background Image
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/admin_bg.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // 🔹 Foreground Login Box
          Center(
            child: Container(
              padding: EdgeInsets.all(30),
              width: 400,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9), // Optional: make slightly transparent
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black12)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Admin Login",
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1b3a54)),
                  ),
                  SizedBox(height: 20),
                  TextField(
                    controller: _adminIdController,
                    decoration: InputDecoration(labelText: 'Admin ID'),
                  ),
                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(labelText: 'Password'),
                    obscureText: true,
                  ),
                  SizedBox(height: 20),
                  if (errorMessage != null)
                    Text(
                      errorMessage!,
                      style: TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF1b3a54),
                    ),
                    child: isLoading
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text('Login', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

}
